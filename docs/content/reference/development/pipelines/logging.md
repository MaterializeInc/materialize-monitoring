---
title: "Logging"
weight: 20
aliases:
  - /reference/internal/pipelines/logging/
---

# Logging Pipeline

This is the authoritative reference for the log-processing pipelines that run on `alloy-agent` and `alloy-gateway`.
The customer-facing [Logs & Events](../../../../logs-and-events/architecture/) section links here for pipeline detail; this page is for repo contributors.

<!--
Agent note: this page documents pipeline *conventions and shape*, not the full per-application match table — that lives in the pipeline sources and changes often. When you change pipeline behavior, attribute it via the implementing PR (see "Attribution and adoption status") rather than restating the whole config here.
-->

## Where the pipelines live

The pipelines are authored as code (see [Authoring](../authoring/)) and rendered to `config.alloy` by `mz-monitoring-build gen-pipelines`:

- `packages/alloy-pipelines/agent.yaml` — the agent pipeline (adopted).
- `packages/alloy-pipelines/gateway.yaml` — the gateway processing pipeline (adopted).
- `packages/alloy-pipelines/gateway-dest-stub.yaml` — the gateway's default egress tail (the passthrough seam + a default `loki.write`), split out so the write destination can be swapped at chart-assembly time. It is not a standalone config; it is validated jointly with `gateway.alloy` (see [Destinations](#destinations)).
- `packages/ref-alloy-pipelines/*.alloy` — the rendered reference pipelines from Cloud, used as the porting target. Not adopted and not checked in as the source of truth; treat the `.alloy` files as a behavioral reference only. The gateway was ported from `staging-gateway.alloy` (the fresher successor to `processor.alloy`).
- `packages/mzmon-lib/schemas/alloy/` — the JSONSchema the YAML validates against.

## Agent pipeline

The agent collects node-local data and forwards it to the gateway with minimal processing:

- **Sources:** `loki.source.journal` (host systemd journal) and `loki.source.file` over pods discovered with `discovery.kubernetes` (role `pod`, filtered to the local node).
- **Relabeling:** `discovery.relabel` normalizes Kubernetes metadata into stable label names (`namespace`, `pod`, `container`, `node`, `app`, `component`) and node attributes (`region`, `zone`, `instance_type`, `nodepool`, …), and builds the `__path__` to the pod log files.
- **Light processing:** `stage.cri` parses CRI-formatted lines; `stage.limit` applies a per-node rate cap; `stage.static_labels` tags the `cluster`.
- **Safety clamp:** `stage.truncate` cuts any line longer than `PIPELINE_LOG_LINE_SAFETY_CLAMP` before it leaves the agent.
  See [Size limits](#size-limits).
- **Forward:** `loki.write` to the gateway at `http://alloy-gateway.$namespace.svc:3100/loki/api/v1/push`.

Tunable inputs: `AGENT_POD_LOG_RATE_LIMIT` (default `5000`), `AGENT_POD_LOG_BURST` (default `20000`), `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`), `CLUSTER_NAME`, `HOSTNAME`.

## Gateway pipeline

The gateway is where normalization, cardinality reduction, and routing happen.

### Receivers

- `loki.source.api` on port **3100** (configurable via `ALLOY_LOKI_PORT`) — Loki push traffic from agents (and any other Loki-push client, including a chained upstream gateway).
- `otelcol.receiver.otlp` on ports **4317** (gRPC) and **4318** (HTTP) — OTLP logs from instrumented applications or forwarders, bridged into the loki pipeline via `otelcol.exporter.loki`.
- `loki.source.kubernetes_events` — Kubernetes events, processed as log lines.

Every component in these pipelines is typed and schema-validated, including the ingress components and the `loki.write` sink.
The `raw:` escape (see [Authoring](../authoring/)) remains available and is currently unused.

### Client-certificate tenancy

With `pipeline.gateway.clientCertificateTenancy` on, a proxy in front of the gateway terminates mTLS,
and passes the verified certificate on in a header.
The OTLP receiver forwards to one of two attributes processors instead of the bridge and `inputMetricProcessor`:

- `clientTenantSubject` reads an RFC 2253 subject,
  as an AWS Application Load Balancer sends in `X-Amzn-Mtls-Clientcert-Subject` and nginx in `$ssl_client_s_dn`.
- `clientTenantXfcc` reads Envoy's `X-Forwarded-Client-Cert`.

Both read the header `GATEWAY_CLIENT_TENANT_HEADER` names, which the chart sets from the values.
Every log record and metric data point then takes its tenant from the CN of the certificate's subject.
The comments on those components in `gateway.yaml` explain the construction.
When you change the gateway, keep these true:

- Only `loki.relabel "clientTenant"` sets `__mzmon_tenant__`, the label `inputProcessor` takes the Loki tenant from.
  `loki.source.api` drops every label that starts with `__`, and `loki.relabel "bridge"` drops this one.
  A new way in that can carry arbitrary labels needs the same drop.
- The tenant attribute is `mzmonTenant`, with no underscore.
  Both OTLP bridges rename attributes into label names, and when two attributes land on one name, they keep whichever their map iteration reaches last.
  Only a name without `_` is safe from a lookalike.
- A new way into the metric pipeline passes `otelcol.processor.transform "localTenant"`, which removes `mzmonTenant`, as `inputBridge` does under this setting.
- Each format's pattern refuses a header that names more than one certificate.
  The collector joins the values of a repeated header with `;`, and Envoy separates appended certificates with `,`.
  A new format needs a pattern that refuses both, and a test case for each.
- Each pattern takes the CN only from a subject with exactly one CN and no `\` or `+`.
  An escape can hide a separator: `O=dept\,CN=victim` puts a second CN inside the organization.
  A `+` joins one to it: `O=dept+CN=victim`.

`packages/mzmon-lib/tests/gateway_client_tenant.rs` sends each forgery it knows of through `alloy run`.
Add a case when you add a way in.

### Processing conventions

These are the conventions a contributor must preserve when editing the gateway `loki.process` pipeline:

- **Level normalization.** A per-application `stage.match` extracts the level,
  then a series of `stage.replace` rules normalize it to one of `CRITICAL`, `ERROR`, `WARN`, `INFO`, `DEBUG`, `TRACE`.
  A line no parser leveled is `UNKNOWN` until the [level detectors](#level-detectors) try it.
- **Drops and limits.** Lines older than the ingestion backlog window are dropped.
  Oversized lines are cut rather than dropped, as [Size limits](#size-limits) describes.
  Per-level rate limits keep `INFO`/unknown chatter bounded while letting `ERROR`/`CRITICAL` through.
- **Label families.** Only a small, stable set is promoted to **Loki labels**: `level`, `app`, `container`, `namespace`, `component`, `job` and `service_name`, plus `unit` on node journal logs (which carry no `namespace`) and `environment_id` for environment namespaces. Everything else identifying — `pod`, `node`, `pod_id`, `container_id`, `region`, `zone`, `nodepool`, `trace_id`, `span_id`, `error`, `msg`, … — is routed to **structured metadata** so it stays queryable without inflating stream cardinality. The `k8s_`-prefixed aliases (`k8s_namespace`, `k8s_app`, `k8s_container`, `k8s_pod`) were **removed**: the first three duplicated the unprefixed labels exactly, and `k8s_pod` was the only stream label a pod name ever had — a pod name is unbounded and changes on every restart, so it belonged in structured metadata from the start. Asserted by `loki::gateway_labels` in the e2e suite, which fails if any of them returns.
- **Two log formats.** `environmentd` and `clusterd` log tracing JSON. `balancerd` and `materialize-operator` log tracing's plain text layer, `<ts> LEVEL <spans>: <target>: <message>`, which carries no `level=` pair for the heuristic scan to find and so needs a parser of its own. Both families are handled; a new Materialize binary belongs in one of them.
- **Timestamps.** Parsed from the source line (`ts`/`timestamp`) as `RFC3339`/`RFC3339Nano` where the application provides one.

> [!WARNING]
>   The label-vs-structured-metadata split is the dominant cost-and-stability lever.
>   Adding a new Loki label multiplies [cardinality](../../../../o11y-glossary/#observability-foundations) — default to structured metadata and promote to a label only when it is low-cardinality and used as a selector.

### Level detectors {#level-detectors}

A line that no per-application parser leveled reaches a sequence of detectors as `UNKNOWN`.
Each detector recognizes one shape of line and sets its level, and the first one to match wins.
The `levelheuristic` structured metadata names the detector that leveled the line, or `none`.
With it, you can group what remains `UNKNOWN`, and audit a leveled line by where its level came from.

The following table lists the detectors in the order they run:

| `levelheuristic` | Matches | Level |
|---|---|---|
| `canary` | The Loki canary's payloads and its per-entry reports | `TRACE` for payloads, `DEBUG` for reports |
| `klog` | `I1108 19:59:31.736880  1 file.go:314] ...`, from any component | `I`, `W`, `E`, or `F` |
| `panic` | `panic: `, `fatal error: `, or `goroutine N [` opening the line, or `panicked at ` anywhere | `CRITICAL` |
| `level_prefix` | A level word opening the line, bare or bracketed, after an optional timestamp and a space or tab | The word |
| `access_log` | An HTTP access log line: common or combined format, or the status first | `ERROR` for 5xx, `WARN` for 4xx, otherwise `INFO` |
| `keyvalue` | A `level=` or `"severity":` pair anywhere in the line | The value |
| `journal_priority` | A journal entry, which carries journald's priority as `journal_priority` | The priority |
| `stacktrace` | A Go, Java, or Python stack-trace frame, including Go's `created by` lines | `ERROR` |
| `keyword` | `error`, `failed`, `failure`, `fatal`, or `exception` as a word, or else `warn`, `warning`, or `deprecated` | `ERROR`, or else `WARN` |
| `go_log` | Go's standard `log` format, `2026/11/08 20:07:09 ...` | `INFO` |
| `fluent_bit_plugin` | A fluent-bit output plugin's trace, `[flb-<plugin>] ...` | `DEBUG` |

The detectors that read a level the line carries run first.
The ones that read severity from the content run next, and the defaults for formats known to carry no level run last.
A line in no recognized format stays `UNKNOWN` rather than being guessed `INFO`.

The agent copies journald's priority keyword to the `journal_priority` label, because a label starting with `__` never leaves the agent.
The gateway drops `journal_priority` after the detectors, so it never becomes a stream label.

Every selector carries a line filter, rendered through YAML, Alloy, and LogQL escaping.
A detector with an escaping mistake still validates and never matches,
so `packages/alloy-pipelines/levels.corpus.yaml` holds a line for every detector.
`packages/mzmon-lib/tests/gateway_level_corpus.rs` runs `inputProcessor` on the pinned Alloy against it, in the `pipelines` CI job.
Add a fixture when you add or change a detector.

### Multi-line records

A Rust panic is written to stderr as a single buffer and split back into one log line per newline by the container runtime.
Read line by line it arrives as roughly twenty unrelated entries.
The header naming the thread and the source location is then indistinguishable from the backtrace around it.
`stage.multiline` reassembles it ahead of every other stage.

The stage is configured by `firstline`, a regular expression matching the **start** of a record.
A line that matches begins a new entry, and a line that does not is appended to the entry in progress.
`firstline` must therefore match every ordinary line of the stream it is applied to.
The continuation lines of a panic are exactly the lines it must not match.

Two log formats appear on the Materialize services, and one expression covers both.

| Stream | An ordinary line starts with | Matched by |
|---|---|---|
| `environmentd`, `clusterd` | `{`, being tracing JSON | `^\{` |
| `balancerd`, `materialize-operator` | an RFC 3339 timestamp, being tracing's plain text format | `^\d{4}-\d{2}-\d{2}T` |
| a panic on any of them | an RFC 3339 timestamp, then `thread '…' panicked at` | `^\d{4}-\d{2}-\d{2}T` |

The stage is scoped by container rather than by namespace, because `firstline` encodes a log format.
A stream whose format never matches `firstline` is unaffected, because entries pass through one at a time until the first match.
A stream whose format matches only intermittently is the case that does damage.
Every line between two matches is absorbed into the earlier one.

Three ordering constraints hold the placement in the pipeline.

| Constraint | Reason |
|---|---|
| Merge ahead of `stage.limit` | The limiter drops entries. A limiter that sheds continuation lines leaves a backtrace with holes in it, which reads as complete and is not |
| Merge ahead of the per-level rate limits | A merged panic costs the limiter one entry rather than twenty, so a crash stops competing with ordinary logs for the same budget |
| Keep the safety clamp after the merge | The clamp then applies to the merged entry. A pathological panic that emits multi-MiB lines keeps its first 1MiB, header and message included, rather than being lost |

`max_wait_time` is the mechanism that delivers a panic rather than a timeout that rarely fires.
While a process is alive, each new `firstline` match flushes its predecessor immediately.
A panic is the last thing a process writes, so nothing follows it to push it out and the block is held until `max_wait_time` elapses.
The agent goes on tailing the log file after the container exits, so the wait is safe.

Merging runs on the gateway rather than on the agent because `firstline` depends on the log format, and the agent is deliberately format-agnostic.
The cost is that the gateway runs two or more replicas behind a service.
A panic whose lines straddle two of the agent's write batches can reach two replicas and remain two entries.
The failure mode is a backtrace split in two rather than one lost.

A merged panic is then classified.
`level` is set to `CRITICAL`, the value the normalization rules already resolve `fatal` and `crit` to.
That level is exempt from both per-level rate limits.
`msg` is set to the source location and the panic message, and `panic_thread` and `panic_location` are recorded as structured metadata.
Classification runs after the per-application blocks, because those set `msg` from JSON that a panic does not contain.
The regular expression is anchored at the start of the entry, so a log line that merely quotes a panic is not mistaken for one.

### Secret filter

The gateway runs a secret filter between two `loki.process` components.
`loki.secretfilter` scans the line and nothing else: never labels and never structured metadata.
So it runs before any stage that copies text out of the line, and everything the gateway stores is derived from redacted text.

An entry passes through the following components in order:

1. `inputPrefilter` merges multi-line records, drops lines older than the backlog window, clamps the line, and applies the global rate limit.
   It then sniffs the level, applies the limit on unlevelled lines to the bulk tier, and replaces card numbers.
2. `loki.relabel.tierFull` and `loki.relabel.tierBulk` each keep one tier.
   They're relabel components rather than `loki.process` drops, so the other tier's lines don't count in `loki_process_dropped_lines_total`.
3. `loki.secretfilter.ingest` scans the full tier, and `loki.secretfilter.ingestBulk` scans the bulk tier: `DEBUG` and `TRACE`.
4. `inputProcessor` parses the line and sets labels and structured metadata.

Every source forwards to `inputPrefilter`, and only the two filter instances forward to `inputProcessor`.
The debug tap is fed by `inputProcessor`, so it never sees a line before the filter does.
`packages/mzmon-lib/tests/gateway_secret_filter.rs` fails if a log source can reach a sink without passing a filter, or if anything else forwards to `inputProcessor`.

The `level` label is set only after parsing, so the sniff reads the level field of the three formats the stack emits: tracing JSON, tracing's plain text, and logfmt.
Each pattern is anchored where its format puts the level.
A line the sniff can't classify goes to the full tier, so a miss costs a scan rather than coverage.

`inputPrefilter` ends with `stage.luhn`, which replaces each run of 13 to 19 digits that passes the Luhn checksum with `<redacted:luhn>`.
It runs in every mode of the filter, and on every line before the tier split, so the bulk tier's scan rate never applies to it.
Its `skip_regex` exempts digits that are part of something else.
Alloy finds the expression's matches without overlap, and skips a run only when one match covers all of it.
An alternative that matches part of a token could use up a character another alternative needed, so each alternative matches a whole token, and their order matters only where two can start at the same character.
`packages/mzmon-lib/tests/gateway_luhn.rs` places a Luhn-valid number beside every pair of neighbours and checks each outcome against a function that states the intent, so an alternative that breaks this fails there.

The following table lists the alternatives in the order the expression tries them:

| Alternative | Exempts | Seen as |
|---|---|---|
| `"(?:[^"\\]\|\\.)*":\s*-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?` | A JSON number after its key, fraction and exponent included | Any JSON log line. A placeholder in its place makes the line invalid JSON, and `inputProcessor` loses its level and fields |
| `\w*[A-Za-z_]\w*` | A word that contains a letter or an underscore | Materialize's 18-digit `si` collection IDs, the Azure VM agent's `etag_` IDs, and container IDs |
| `\d+\.\d+` | A decimal number, with digits on both sides of the point | Ratios, and the timestamp in a Go pseudo-version such as `v1.2.2-0.<timestamp>-<hash>` |
| `1(?:\d{18}\|\d{15}\|\d{12})` | An epoch timestamp in milliseconds, microseconds, or nanoseconds: exactly 13, 16, or 19 digits that start with `1` | The frontiers Materialize logs |
| `20\d{12}` | A compact `yyyymmddhhmmss` timestamp | Go pseudo-versions without the `0.` |

The JSON alternative matches the key whole, escapes included.
So a key made of digits, such as a timestamp, still counts, and an escaped quote can't end a key, so a card number in JSON escaped inside a string is still replaced.

The word alternative comes before the timestamps, which would otherwise take 16 digits of an 18-digit number followed by a letter and leave the rest uncovered.
Inside the timestamp alternative, the longest width comes first for the same reason.
The leading `1` holds until 2033-05-18, and `gateway_luhn.rs` starts failing a year before.
No card number is 14 digits long and starts with `20`.

Each exemption has a cost:

- A card number written as a JSON number, or directly against a letter or an underscore, passes.
- A number in a JSON array has no key before it, so one that passes the checksum still breaks its line's JSON.
- A number after a word and a point, such as `x1.`, isn't a decimal, so one that passes the checksum is still replaced.

A `stage.match` on the placeholder feeds `stage.metrics`, which counts changed lines in `loki_process_custom_luhn_redacted_lines_total`.
`gateway_luhn.rs` runs the prefilter on the pinned Alloy with card numbers and Luhn-valid timestamps it generates, so the repository commits no card-shaped number.

A third instance, `loki.secretfilter.shadow`, measures the rules without enforcing them.
When `pipeline.logging.secretFilter.mode` is `shadow`, `inputPrefilter` also forwards every line to it, and `loki.process.secretfilterShadow` keeps only the lines it redacted, labels them `secretfilter="shadow"`, and passes them to `inputProcessor`.
It drops the rest under the reason `secretfilter shadow`.
The shadow instance writes a placeholder of its own, `<redacted-shadow:RULE_ID>`, and the check looks for that.
So text the original already carried can't pass for a redaction: `inputPrefilter`'s `<redacted:luhn>`, a placeholder from a filter upstream, or Loki's log of a query that searched for `<redacted:`.
A last `stage.replace` rewrites a kept copy's placeholders to `<redacted:RULE_ID>`, so a stored copy reads as the ingest instances would have written it.
`gateway_shadow_keep.rs` runs the branch on the pinned Alloy against each of these cases.
Copies skip `inputProcessor`'s rate limits and have a per-namespace limit of their own in `secretfilterShadow`, 100 lines per second with a burst of 1,000.
That way a rule that matches most of a namespace's lines can't spend the budget its originals need.
The Alloy dashboard's guard-drops panel excludes everything `secretfilterShadow` drops, by component, because its limit drops under the same reason as the main path's.
The label is `secretfilter` rather than `job`, because `inputProcessor` parses some sources by `job`.
In any other mode, the chart removes the shadow receiver from `inputPrefilter`'s `forward_to` as it renders the gateway config, and fails the render if that entry stops matching.
An idle branch would still cost about 6% of the log path's CPU in the copy and the drop.

Both instances replace each secret with `<redacted:RULE_ID>`, where `RULE_ID` is the ID of the Gitleaks rule that matched.
The placeholder carries no hash, because Alloy's `$SECRET_HASH` is an unsalted SHA-1 that confirms any guessed secret.
A line that runs past `GATEWAY_SECRETFILTER_TIMEOUT` is forwarded with whatever was redacted and the label `secretfilter="timed-out"`.
The shadow instance drops such a copy instead, because once labeled `shadow` it would read as a complete result.

Both instances ship with `rate` set to `0`, which forwards every line unscanned and counts it in `loki_secretfilter_entries_bypassed_total`.
The mode `on` sets `GATEWAY_SECRETFILTER_RATE` and `GATEWAY_SECRETFILTER_BULK_RATE` to `1` in the gateway's env ConfigMap, unless `pipeline.env` already sets them.
The Terraform module's `secret_filter` input sets the mode.
<!-- TODO(DEP-313): drop the rate-0 paragraph once shadow mode has run and the default rate is 1. -->

#### Rule files

Both instances read `packages/alloy-pipelines/secretfilter/ingest.toml`: the Gitleaks defaults that Alloy bundles, plus Materialize's own rules.
`make pipelines` copies it to `pre-rendered/secretfilter/`, and the chart adds each rule file to the gateway's ConfigMap as `secretfilter-<name>`.
The subchart mounts that ConfigMap at `/etc/alloy/`, so the rules sit beside the config that reads them, and overriding the gateway's extra mounts can't drop them.
Alloy doesn't start without the file.

`packages/mzmon-lib/tests/secretfilter_corpus.rs` runs each rule file through the Alloy binary against `ingest.corpus.yaml`.
The corpus lists lines that must be redacted, with the rule that fires on each, and lines that must pass untouched.
The pipelines CI job runs it on the pinned Alloy version, including on every Alloy upgrade, because the default rules change between releases.
When you change a rule, add a fixture that the change makes pass.
Elsewhere the test skips when `alloy` isn't on your `PATH`; set `MZMON_REQUIRE_ALLOY=1` to make it fail instead.

Keep every shipped rule file flat: one `[extend]` section holding only `useDefault = true`.
Gitleaks follows two levels of `[extend]`, and a third loads without the default rules, so the one level left over belongs to the customer.
Two instances in one Alloy process that load a file extending another by `path` race at startup, and one of them can come up with no rules at all.
`gateway_secret_filter.rs` fails if an instance reads anything but a shipped rule file.

For the design and the layers that follow, see [Secret Filtering](../../design-docs/20260924-log-secret-filtering/).

### Size limits

Neither pipeline drops a line for its size.
Each cuts the line with `stage.truncate` instead, and appends a suffix that names the rule that cut it.
Alloy counts the suffix inside the limit, so a cut value is exactly the limit long.
A cut is by byte, so it can split a multi-byte character, which Loki's API returns as `�`.

The following table lists the rules in the order an entry meets them:

| Where | Cuts | Limit | Suffix |
|---|---|---|---|
| Agent, last stage of `node_logs` and `pod_logs` | The line | `PIPELINE_LOG_LINE_SAFETY_CLAMP`, default `1MiB` | `[TRUNCATED:SAFETYCLAMP]` |
| Gateway, `inputPrefilter`, after the multi-line merge | The line | `PIPELINE_LOG_LINE_SAFETY_CLAMP`, default `1MiB` | `[TRUNCATED:SAFETYCLAMP]` |
| Gateway, last stage of `inputProcessor` | The line | `GATEWAY_LOG_LINE_SIZE_LIMIT`, default `240KiB` | `[TRUNCATED:LINE]` |
| Gateway, last stage of `inputProcessor` | The line | `250KiB`, fixed | `[TRUNCATED:FIELDS]` |
| Gateway, last stage of `inputProcessor` | Every label value | `2KiB`, fixed | `[TRUNCATED:FIELDS]` |
| Gateway, last stage of `inputProcessor` | Each structured metadata value the gateway sets, except `msg` | `512B`, fixed | `[TRUNCATED:FIELDS]` |
| Gateway, after `inputProcessor` promotes `msg` | Every other structured metadata value: `msg`, and keys a push client sends | `16KiB`, fixed | `[TRUNCATED:FIELDS]` |

The safety clamp bounds what the pipelines carry and work on.
The gateway clamps as well as the agent, because OTLP, Kubernetes events, the agent sidechannel, and other Loki push clients reach the gateway unclamped.
The multi-line merge can also join lines into an entry longer than any one of them.
Clamping keeps the start of a pathological line, which usually says what it is.
A clamped JSON or logfmt line no longer parses, so it reaches Loki without its fields.

A line under the clamp parses in full, because the gateway parses before its last stages cut anything.
A JSON line of 500KiB therefore still yields its level, timestamp, and fields, and only the stored line is cut to the line limit.
The structured metadata budget later on this page still applies to those fields.

The last-stage rules exist because Loki refuses an entry over its limits rather than shortening it, and `loki.write` doesn't retry the refusal.
The figures in the following list come from measuring Loki 3.7.8.
Loki 3.7.10, the version the chart deploys, has the same default limits.
With those defaults, Loki refuses the following:

- A line longer than 256KiB (262,144 bytes).
- A label value longer than 2,048 bytes.
- An entry whose structured metadata totals more than 64KiB (65,536 bytes), key names included.

The fixed `250KiB` rule holds whatever `GATEWAY_LOG_LINE_SIZE_LIMIT` says, so the line always fits.
If you set the variable above `250KiB`, the fixed rule cuts instead, with the `[TRUNCATED:FIELDS]` suffix.
The `2KiB` label rule is Loki's own label limit.
The labels the gateway sets are short Kubernetes names, so the rule catches labels a Loki push client brings.

The structured metadata limit is a total, so the gateway splits it into a budget rather than capping each value:

- Each key the gateway sets, except `msg`, gets `512B`.
- `msg` gets `16KiB`, because the event feeds on the dashboards display it.
- `16KiB` is held back for structured metadata a Loki push client sends itself.

Every value the gateway sets, except the Kubernetes metadata, is a copy of part of the line, and the line keeps it in full, so a cut loses convenience rather than data.

The reserve exists because `loki.source.api` keeps the structured metadata a client sends, and the gateway can't bound it.
Alloy has no stage that drops structured metadata by pattern, or that limits a key's name or the number of keys.
A push client whose own structured metadata totals more than `16KiB` can still take an entry past Loki's limit, and Loki refuses that entry.
Keep a push client's own structured metadata under the reserve, or drop it at the client.

The `512B` rule names the keys the gateway sets rather than matching every key.
A `msg` that arrives as structured metadata, from a chained gateway or another push client, then keeps `16KiB` even when the gateway can't extract a `msg` from the line again.
The `16KiB` rule that follows matches every key, so it bounds `msg` and any key a client adds.

`msg` is promoted between the two rules and cut as structured metadata.
Alloy silently skips promoting a value that isn't valid UTF-8, so cutting `msg` in the extracted map first could lose it entirely.

`packages/mzmon-lib/tests/gateway_loki_limits.rs` walks `inputProcessor` in order and redoes the sum, reserve included.
The test fails in the following cases:

- A structured metadata key is promoted after the limits run.
- A key the gateway sets is missing from the `512B` rule's `sources`.
- The total, with the reserve, exceeds 64KiB.
- A rule cuts an incoming `msg` below its own limit.

Both variables need a unit, such as `1MiB` or `512KiB`.
A bare number fails the configuration load.
Every cut increments `loki_process_truncated_fields_total`, labeled by `field`.
The `oversized-log-lines` alert in `dev-alerts.yaml` fires on line cuts, for the people who write the software emitting them.

### Destinations

`inputProcessor` does not forward to a sink directly. It forwards to `loki.process.egress.receiver` — a **type-neutral passthrough seam** — plus the local debug tap. The seam and the actual sink live in `gateway-dest-stub.yaml`, split out so the destination can be swapped at chart-assembly time without editing the processing pipeline. Because `gateway.alloy` references a component it does not define, the two files are validated **jointly** (`make pipelines` concatenates them and runs `alloy validate`, the way alloy loads a config directory).

- **Logs → destinations.** The chart renders one writer per log destination in `pipeline.destinations` and lists each one in `loki.process "egress"`'s `forward_to`.
  A `loki` destination is a `loki.write` labeled with its name.
  An `otlp` destination is `otelcol.receiver.loki` → `otelcol.processor.batch` → an OTLP exporter, all labeled `dest_<name>`, and its metrics come off `otelcol.processor.filter "egress"` through its own tier filter.
  The helpers are in `charts/materialize-monitoring/templates/_destination_helpers.tpl`.
  The stub wires `loki.process "egress"` to `loki.write "loki"`, the default destination's label, reading `GATEWAY_LOKI_DEST` with an in-cluster fallback, and leaves auth out.
  Each destination reads its URL from `GATEWAY_<NAME>_DEST`, so the default `loki` destination keeps `GATEWAY_LOKI_DEST`.
- **Swapping the destination.** A deployment renders its own egress tail — keeping the `loki.process "egress"` label as the contract — and points its `forward_to` at any `loki.LogsReceiver`: a different `loki.write`, an `otelcol.receiver.loki.<label>.receiver` bridge, or a fan-out to several sinks. The target must be a real component reference; it cannot be a runtime env string (`forward_to` is a capsule, so alloy rejects a string at load).
- **Recording-rule metrics → long-term metric store.** The [Loki Ruler](../../../../logs-and-events/architecture/#ruler) remote-writes recording-rule samples back through the gateway, which forwards them to Thanos via `prometheus.remote_write` alongside the metrics pipeline (see [Metrics](../metrics/)). *(Design target — this leg is not yet wired in `gateway.yaml`.)*

Tunable inputs: `ALLOY_LOKI_PORT` (default `3100`), `GATEWAY_LOKI_DEST` (default in-cluster Loki push URL), `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`), `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), `CLUSTER_NAME` (the `cluster` fallback for lines that arrive without one, default `default`), `GATEWAY_SECRETFILTER_RATE` and `GATEWAY_SECRETFILTER_BULK_RATE` (default `0`, no scanning), `GATEWAY_SECRETFILTER_TIMEOUT` (default `0s`, no limit).

## Attribution and adoption status

Pipeline behavior is **change-tracked via pull requests** against the sources above; cite the implementing PR when you change a stage, a label family, or an endpoint, rather than only editing prose here.
Per-component history is captured in the repo `CHANGELOG.md` and the [Releasing](../../releasing/) flow.

Current status (see the [Roadmap](../../roadmap/)):

- **Agent pipeline** — adopted in `packages/alloy-pipelines/agent.yaml`.
- **Gateway pipeline** — adopted in `packages/alloy-pipelines/gateway.yaml` (processing) + `packages/alloy-pipelines/gateway-dest-stub.yaml` (default egress tail), ported from `packages/ref-alloy-pipelines/staging-gateway.alloy` (the `sample_processor` debug-sampling variant was intentionally not ported). The `inputProcessor` block renders line-for-line against the reference, apart from the multi-line handling above, which the reference does not have. Still deferred: `loki.write` auth, and the recording-rule remote-write leg.

## See more

- [Authoring](../authoring/) — schema model and how to extend it.
- [Metrics](../metrics/) — the metrics-side pipeline conventions.
- [Logs & Events](../../../../logs-and-events/architecture/) — the customer-facing architecture this pipeline feeds.
