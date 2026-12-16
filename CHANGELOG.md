# materialize-monitoring Changelog

<!-- This repo uses different versioning streams for its artifacts.
Artifacts are mapped out in packages/components.yaml.
Unreleased sections are placeholders ("_Changes Pending_") until a
version-update/<component> PR populates and releases them; that PR also bumps
the component's version_paths. See reference/development/versioning.md and
reference/development/releasing.md.
-->

## Pipelines v0.14.0 (Unreleased)

_Changes Pending_

## materialize-monitoring Optional CRDs v0.5.0 (Unreleased)

_Changes Pending_

## materialize-monitoring (Helm chart + Terraform module) v1.14.0 (Unreleased)

_Changes Pending_

## materialize-monitoring (Helm chart + Terraform module) v1.13.0

* Update quay.io/prometheus/alertmanager Docker tag to v0.35.1
    * [materialize-monitoring#794](https://github.com/MaterializeInc/materialize-monitoring/pull/794)
    * [`v0.35.1`](https://redirect.github.com/prometheus/alertmanager/releases/tag/v0.35.1): 0.35.1 / 2026-11-24
* Update ghcr.io/jkroepke/access-log-exporter Docker tag to v1.0.4
    * [materialize-monitoring#792](https://github.com/MaterializeInc/materialize-monitoring/pull/792)
    * [`v1.0.4`](https://redirect.github.com/jkroepke/access-log-exporter/compare/v1.0.3...v1.0.4)
* Update quay.io/prometheus/node-exporter Docker tag to v1.13.1
    * [materialize-monitoring#799](https://github.com/MaterializeInc/materialize-monitoring/pull/799)
    * [`v1.13.1`](https://redirect.github.com/prometheus/node_exporter/releases/tag/v1.13.1): 1.13.1 / 2026-11-19
* Update alertmanager Helm Chart to v2.5.2
    * [materialize-monitoring#707](https://github.com/MaterializeInc/materialize-monitoring/pull/707)
    * [`v2.5.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.5.2)
* Update kube-state-metrics Helm Chart to v9.1.0
    * [materialize-monitoring#783](https://github.com/MaterializeInc/materialize-monitoring/pull/783)
    * [`v9.1.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-9.1.0)
* Add Terraform inputs for image registries, hardened images, and pull secrets
    * [materialize-monitoring#788](https://github.com/MaterializeInc/materialize-monitoring/pull/788)
    * The Terraform module adds `image_registries`, `hardened_images`, and `image_pull_secrets`, which apply the chart's `profiles/registry/` overlays without hand edits.
    * `profiles/registry/chainguard.values.yaml` now sets a release-line tag, such as `v0.42`, for every image. These tags float to each new patch. To hold a patch, set an exact `tag` that you have confirmed is in your Chainguard organization.
        * node-exporter and the postgres-exporter use `v1.13` and `v0.21`, one minor version ahead of the chart's pins, because Chainguard no longer publishes the pinned lines.
        * The profile now maps the Loki gateway's access-log exporter and the postgres-exporter.
        * The profile no longer moves the Thanos Ruler's rule-import sidecar, which stays on `docker.io/alpine/kubectl`.
    * `profiles/registry/pull-secret.values.yaml` now covers the postgres-exporter.
    * `grafana.plugins` works on hardened Grafana images. The docs no longer tell you to bake plugins into a derived image for that reason.
* use the correct format for config.kubernetes.io/depends-on
    * [materialize-monitoring#785](https://github.com/MaterializeInc/materialize-monitoring/pull/785)
    * fixed: use the correct format for config.kubernetes.io/depends-on
* Update Grafana to 13.3.2 and the Grafana Operator to v5.26.0
    * [materialize-monitoring#782](https://github.com/MaterializeInc/materialize-monitoring/pull/782)
    * **Upgrade `materialize-monitoring-crds` before `materialize-monitoring`.** Grafana Operator `v5.26.0` watches the new `GrafanaSilence` kind and fails to start until its CRD exists. The Terraform module already applies the CRDs release first.
    * Grafana moves to `13.3.2`, a security release that fixes CVE-2026-107561 and CVE-2026-88960.
    * Grafana Operator moves to `v5.26.0`, with its chart:
        * The new `GrafanaSilence` CRD manages silences in Grafana Alerting. The CRDs chart installs it; `grafana-operator-crds.crds.grafanasilences.enabled` turns it off.
        * The operator rejects a `GrafanaDashboard` that holds a v2 dashboard document before calling Grafana. Deliver v2 dashboards with `GrafanaManifest`, as the bundled dashboards do.
        * `GrafanaNotificationPolicy` routes are ordered deterministically, and `GrafanaMuteTiming` entries stay in the `Grafana` status across operator restarts.
    * The `grafana` subchart moves to `14.5.0`, which changes nothing this chart renders.
* Update the loki, alloy, alertmanager, and node-exporter subcharts and three pinned images
    * [materialize-monitoring#771](https://github.com/MaterializeInc/materialize-monitoring/pull/771)
    * Subchart updates:
        * `alertmanager` `2.5.1`. The Alertmanager image doesn't change: the chart already pins `v0.35.0`, and the `app.kubernetes.io/version` label now matches it.
        * `alloy` `1.16.0`, for the agent and the gateway. The subchart's only change is its app version, `v1.22.0`, which is the Alloy release the chart's `mzmon-alloy` image already runs.
        * `loki` `21.5.0`. None of the upstream changes reach what this chart renders: they touch the rollout operator, which this chart doesn't deploy, and an image tag the chart pins itself.
        * `prometheus-node-exporter` `5.2.0`. The node-exporter DaemonSet's liveness and readiness probes now time out after 5 seconds instead of 1. The node-exporter image stays at `v1.12.1`.
    * Image updates:
        * The Alertmanager config reloader, `prometheus-config-reloader`, moves to `v0.95.2`. Its log lines now always put `ts` before `level`.
        * Loki's cache metrics exporter, `memcached-exporter`, moves to `v0.18.0`. It exports more memcached statistics, including expired and flushed gets, extstore activity, and slab rebalancer activity. The metric registry doesn't list them, so only a destination at `minMetricImportance: all`, such as the bundled Thanos, receives them.
        * The Loki gateway's `access-log-exporter` sidecar moves to `1.0.3`, a dependency-only release.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Update Rust crate anyhow to v1.0.105
        * [materialize-monitoring#795](https://github.com/MaterializeInc/materialize-monitoring/pull/795)
        * [`v1.0.105`](https://redirect.github.com/dtolnay/anyhow/releases/tag/1.0.105)
    * Update Rust crate kube to v4.2.1
        * [materialize-monitoring#796](https://github.com/MaterializeInc/materialize-monitoring/pull/796)
        * [`v4.2.1`](https://redirect.github.com/kube-rs/kube/releases/tag/4.2.1)
    * Update Rust crate clap to v4.6.10
        * [materialize-monitoring#778](https://github.com/MaterializeInc/materialize-monitoring/pull/778)
        * [`v4.6.10`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#4610---2026-11-24)
        * [`v4.6.9`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#469---2026-11-20)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#751](https://github.com/MaterializeInc/materialize-monitoring/pull/751)

  </details>

## Benchmark Images v0.2.0 (Unreleased)

_Changes Pending_

## materialize-monitoring (Helm chart + Terraform module) v1.12.0

* Update loki Helm Chart to v21.4.1
    * [materialize-monitoring#711](https://github.com/MaterializeInc/materialize-monitoring/pull/711)
    * [`v21.4.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.4.1)
    * [`v21.4.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.4.0)
    * [`v21.3.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.3.1)
    * [`v21.3.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.3.0)
    * [`v21.2.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.2.3)
    * [`v21.2.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.2.2)
    * [`v21.2.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.2.1)
    * [`v21.2.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.2.0)
    * [`v21.1.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.1.3)
    * [`v21.1.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.1.2)
    * [`v21.1.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.1.1)
    * [`v21.1.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.1.0)
* Update Loki to v3.7.10 and the Loki gateway's nginx to 1.31.9
    * [materialize-monitoring#753](https://github.com/MaterializeInc/materialize-monitoring/pull/753)
    * Loki `3.7.10` is a bug-fix and dependency release: it fixes a shutdown deadlock when the internal server is enabled, and updates `golang.org/x/net` and `golang.org/x/crypto`.
    * The Loki gateway runs nginx `1.31.9` from a new repository, `docker.io/nginx/nginx-unprivileged`, which replaces `docker.io/nginxinc/nginx-unprivileged`. Upstream publishes no new tags to the old repository.
        * If you mirror images into a private registry and set `loki.gateway.image.registry`, mirror the new repository. If you also set `loki.gateway.image.repository`, update it to the new path.
        * The Chainguard registry profile's `loki.gateway.image.tag` moves to `1.31.9`.

### Dependencies

* <details><summary>Included Pipelines @ v0.12.0..v0.13.0</summary>

    * Alert when kube-state-metrics, cAdvisor or node-exporter is not scraped (CLO-429)
        * [materialize-monitoring#762](https://github.com/MaterializeInc/materialize-monitoring/pull/762)

  </details>

* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Add mz-monitoring-benchmark, a load generator that impersonates Materialize
        * [materialize-monitoring#758](https://github.com/MaterializeInc/materialize-monitoring/pull/758)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.11.0

* Take the gateway's OTLP tenant from a proxy's client-certificate header
    * [materialize-monitoring#755](https://github.com/MaterializeInc/materialize-monitoring/pull/755)
    * Added `pipeline.gateway.clientCertificateTenancy`, which takes each OTLP request's tenant from the client certificate a TLS-terminating proxy verified. It reads an AWS Application Load Balancer's, nginx's, or Envoy's header. It's off by default and meant for Materialize's control plane.
    * The custom-sources entry point for OTLP metrics is now `otelcol.processor.transform.localTenant.input`. The previous entry point, `inputMetricProcessor`, still works.
* Add the callHome.level consent ladder (DEP-280)
    * [materialize-monitoring#745](https://github.com/MaterializeInc/materialize-monitoring/pull/745)
    * Added `callHome.level`, which chooses how much telemetry crosses to Materialize's control plane: `off` (the default), `heartbeat`, `alerts`, `metrics`, or `diagnostics`. `heartbeat` sends the call-home heartbeat, `alerts` adds `ALERTS`, `metrics` sends the `essential` tier, and `diagnostics` adds logs at `WARN` and above. `profiles/call-home.values.yaml` sets `diagnostics`; set `callHome.level` after it for another level.
    * `pipeline.destinations.controlPlane` is now built by `callHome.level`. An entry there can only send less than the level, and at `off` the render fails unless the entry is `enabled: false`. If you wrote this destination by hand, set `callHome.level` instead. Overrides that sent more than the profile, such as `metrics.minMetricImportance: recommended` or `logs.keepUnknown: true`, now fail the render. Narrower tiers, such as `metrics.minMetricImportance: alerts`, are accepted.
    * At `diagnostics`, the gateway's secret filter is on whatever `pipeline.logging.secretFilter.mode` says. The call-home profile no longer sets the mode.
* Add the call-home heartbeat and the alerts metric tier (DEP-281, DEP-282)
    * [materialize-monitoring#746](https://github.com/MaterializeInc/materialize-monitoring/pull/746)
    * `minMetricImportance` takes two narrower tiers above `essential`: `heartbeat`, the call-home heartbeat, and `alerts`, which adds `ALERTS`. A destination at `alerts` forwards alert state without any other metric.
    * `ALERTS` moves from the `essential` tier to `alerts`. `essential` and every wider tier still include it, so no destination stops receiving it.
    * The chart installs a `PrometheusRule`, `<fullname>-mzmon-heartbeat`, recording the call-home heartbeat: `mzmon:heartbeat`, `mzmon:build_info:count`, `mzmon:node_uname_info:count`, `mzmon:environment_info`, `mzmon:cluster_created_timestamp_seconds`, `mzmon:rules:count`, and `mzmon:rule_evaluation_failures:rate5m`. Destinations at `essential` or wider receive these series too. It installs where the bundled Thanos and its ServiceMonitors are on.
    * `thanos` is a new derived rule capability, present when the chart runs Thanos and collects its metrics.
    * The `alloy` rule capability is also derived from a monitored Alloy gateway, so rules reading Alloy's own metrics install where only the gateway runs.
* Trust a private CA for outbound TLS (DEP-236)
    * [materialize-monitoring#744](https://github.com/MaterializeInc/materialize-monitoring/pull/744)
    * Trust a private CA for outbound TLS
        * Create a ConfigMap or a Secret named `mzmon-trust-bundle` to add your CAs to the roots Loki, Thanos, both Alloy roles, and Alertmanager trust for outbound connections, such as an S3-compatible store behind a private CA or a webhook behind a TLS-intercepting proxy. The ConfigMap mounts every key, which suits a trust-manager `Bundle`. The Secret mounts only its `ca.crt` key. Restart the pods after you create or change it. In-cluster mTLS hops are unaffected. See "Trust a private CA" on the Securing page.
        * With the Terraform module, pass the CAs as `trust_bundle_ca_pem`. The module creates the ConfigMap before it installs the release, and rolls the pods that read it when the PEM changes. Under the split-namespace profile, list the consumers' namespaces as `trust_bundle_namespaces`. Set `trust_bundle_enabled = true` when the PEM comes from a resource in the same apply.
        * Those pods gain `SSL_CERT_DIR` and two optional volumes, so they restart once on upgrade. The new defaults are in `global.extraEnv`, `global.extraVolumes`, `global.extraVolumeMounts`, Alloy's `controller.volumes.extra` and `alloy.mounts.extra`, and Alertmanager's `extraVolumes`, `extraVolumeMounts`, and `extraEnv`. If you replace one of those lists, restate the trust-bundle entries.

### Dependencies

* <details><summary>Included Pipelines @ v0.12.0..v0.13.0</summary>

    * Tune the ingest rules and the card-number skip on install data (DEP-313)
        * [materialize-monitoring#757](https://github.com/MaterializeInc/materialize-monitoring/pull/757)
    * Add a Compliance tab to Alloy Meta Monitoring (DEP-316)
        * [materialize-monitoring#756](https://github.com/MaterializeInc/materialize-monitoring/pull/756)
    * Replace payment card numbers at the gateway with stage.luhn (DEP-310)
        * [materialize-monitoring#749](https://github.com/MaterializeInc/materialize-monitoring/pull/749)
        * The gateway replaces payment card numbers in log lines with `<redacted:luhn>`, in every secret-filter mode. Epoch timestamps in milliseconds, microseconds, and nanoseconds are exempt, and so are JSON numbers, so a JSON line stays JSON. `loki_process_custom_luhn_redacted_lines_total` counts the changed lines by stream.

  </details>

* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Update Rust crate jsonschema to v0.61.2
        * [materialize-monitoring#748](https://github.com/MaterializeInc/materialize-monitoring/pull/748)
        * [`v0.61.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0612---2026-11-12)
    * Update Rust crate zip to v9.5.1
        * [materialize-monitoring#735](https://github.com/MaterializeInc/materialize-monitoring/pull/735)
        * [`v9.5.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#951---2026-11-10)

  </details>

## Benchmark Images v0.1.0

* Add mz-monitoring-benchmark, a load generator that impersonates Materialize
    * [materialize-monitoring#758](https://github.com/MaterializeInc/materialize-monitoring/pull/758)

## Benchmark Images v0.0.0

* Bootstrapped.

## Container Images v0.11.0 (Unreleased)

_Changes Pending_

## materialize-monitoring (Helm chart + Terraform module) v1.10.0

* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.22.0
    * [materialize-monitoring#743](https://github.com/MaterializeInc/materialize-monitoring/pull/743)
* Update grafana monorepo
    * [materialize-monitoring#714](https://github.com/MaterializeInc/materialize-monitoring/pull/714)
    * [`v13.3.1`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1331-2026-11-10)
    * [`v14.4.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.4.1)
* Update ghcr.io/jkroepke/access-log-exporter Docker tag to v1.0.2
    * [materialize-monitoring#731](https://github.com/MaterializeInc/materialize-monitoring/pull/731)
    * [`v1.0.2`](https://redirect.github.com/jkroepke/access-log-exporter/compare/v1.0.1...v1.0.2)
* Update thanos Helm Chart to v0.49.0
    * [materialize-monitoring#732](https://github.com/MaterializeInc/materialize-monitoring/pull/732)
    * [`v0.49.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.49.0)
* Serve Grafana over HTTPS from its external certificate
    * [materialize-monitoring#739](https://github.com/MaterializeInc/materialize-monitoring/pull/739)
    * New `grafana-https` profile, for a Grafana behind an L4 load balancer: Grafana serves the certificate `certificates.external` issues, on Service port 443, and reloads it on renewal. The probes and Grafana's ServiceMonitor switch to HTTPS, and grafana-operator connects over HTTPS. New `connections.grafana.tls` sets how grafana-operator verifies Grafana's certificate. The render refuses an HTTPS Grafana that is missing its certificate files, an HTTPS probe, an HTTPS scrape, or an `https://` `root_url`.
    * The Terraform module serves Grafana over HTTPS whenever `grafana_external_dns_names` issues it a certificate, with `root_url` set to the first name. `grafana_url` becomes `https://`.
* Update quay.io/prometheus/alertmanager Docker tag to v0.35.0 (and use distroless)
    * [materialize-monitoring#705](https://github.com/MaterializeInc/materialize-monitoring/pull/705)
    * Alertmanager runs upstream's distroless image, `v0.35.0-distroless`, which has no shell or package manager. `amtool` is still in the image.
        * The Chainguard and Docker Hardened Images registry profiles now set `alertmanager.image.tag` without the suffix, which neither vendor publishes. The DHI profile's tag also drops the leading `v`, as DHI spells its versions.
    * [`v0.35.0`](https://redirect.github.com/prometheus/alertmanager/releases/tag/v0.35.0): 0.35.0 / 2026-11-09
* Update kube-state-metrics Helm Chart to v9.0.1
    * [materialize-monitoring#724](https://github.com/MaterializeInc/materialize-monitoring/pull/724)
    * [`v9.0.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-9.0.1)
* Default Thanos Receive to replication factor 2
    * [materialize-monitoring#727](https://github.com/MaterializeInc/materialize-monitoring/pull/727)
    * Thanos Receive's default replication factor is 2, down from 3, in the base values and every shipped profile. Thanos gives a factor of 2 a write quorum of 1, so Receive still survives the loss of one pod, and each pod holds two thirds of the series instead of all of them. The upgrade rolls the Receive StatefulSet one pod at a time. To keep a factor of 3, set `thanos.receive.extraArgs` to `["--receive.replication-factor=3"]`, restating any TLS flags your install carries. See "Thanos Receive: replication factor 2" on the upgrading page.
    * The render-time check no longer warns at replication factor 2, and its PodDisruptionBudget check uses Thanos's quorum of 1 at that factor.
* Update prometheus-postgres-exporter Helm Chart to v8.2.5
    * [materialize-monitoring#636](https://github.com/MaterializeInc/materialize-monitoring/pull/636)
    * [`v8.2.5`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-postgres-exporter-8.2.5)
    * [`v8.2.4`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-postgres-exporter-8.2.4)
    * [`v8.2.3`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-postgres-exporter-8.2.3)
    * [`v8.2.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-postgres-exporter-8.2.2)
    * [`v8.2.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-postgres-exporter-8.2.1)

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Update Rust crate rustls-pki-types to v1.16.0
        * [materialize-monitoring#736](https://github.com/MaterializeInc/materialize-monitoring/pull/736)
    * Update Rust crate zip to v9.5.0
        * [materialize-monitoring#704](https://github.com/MaterializeInc/materialize-monitoring/pull/704)
        * [`v9.5.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#950---2026-11-08)
        * [`v9.4.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#942---2026-11-07)
        * [`v9.4.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#941---2026-11-06)
        * [`v9.4.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#940---2026-11-05)
    * Update Rust crate uuid to v1.29.2
        * [materialize-monitoring#726](https://github.com/MaterializeInc/materialize-monitoring/pull/726)
        * [`v1.29.2`](https://redirect.github.com/uuid-rs/uuid/releases/tag/v1.29.2)
    * Update Rust crate jsonschema to 0.61.0
        * [materialize-monitoring#721](https://github.com/MaterializeInc/materialize-monitoring/pull/721)
        * [`v0.61.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0610---2026-11-08)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.9.0

* Add footgunOverrides to downgrade validation errors and silence warnings
    * [materialize-monitoring#722](https://github.com/MaterializeInc/materialize-monitoring/pull/722)
    * New `footgunOverrides` value for a validation check that's wrong about your install. `footgunOverrides.downgradeErrors` takes regular expressions; an error that matches one is reported as a warning, and the render continues. `footgunOverrides.silenceWarnings` takes regular expressions; a warning that matches one is dropped. A downgraded error is never silenced, and a `downgradeErrors` expression that matches no error adds a warning. See "Override a validation check" on the Helm install page.
* Let a release address components another release runs
    * [materialize-monitoring#719](https://github.com/MaterializeInc/materialize-monitoring/pull/719)
    * New `otherReleases` value for a stack split across several releases of `materialize-monitoring`. Set `otherReleases.<component>: true` in each release for each component another release runs. The keys are `alloy-agent`, `alloy-gateway`, `loki`, `thanos`, and `alertmanager`. The release then addresses that component without failing validation, and Grafana provisions its data sources. See "Split the stack across releases" on the Helm install page.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Update Rust crate serde-saphyr to v2.1.1
        * [materialize-monitoring#703](https://github.com/MaterializeInc/materialize-monitoring/pull/703)
        * [`v2.1.1`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#211)
        * [`v2.1.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#210)
    * Update Rust crate uuid to v1.29.1
        * [materialize-monitoring#710](https://github.com/MaterializeInc/materialize-monitoring/pull/710)
        * [`v1.29.1`](https://redirect.github.com/uuid-rs/uuid/releases/tag/v1.29.1)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.8.0

* Add pipeline.gateway.customSources for raw gateway Alloy config
    * [materialize-monitoring#713](https://github.com/MaterializeInc/materialize-monitoring/pull/713)

## materialize-monitoring (Helm chart + Terraform module) v1.7.1

* Revert "Update quay.io/prometheus-operator/prometheus-config-reloader Docker tag to v0.95.1"
    * [materialize-monitoring#708](https://github.com/MaterializeInc/materialize-monitoring/pull/708)
    * Reverted prometheus-config-reloader due to [missing architectures](https://github.com/prometheus-operator/prometheus-operator/issues/8953)

## Prometheus Scrapers v0.7.0 (Unreleased)

_Changes Pending_

## mzmon-lib (shared library) v0.16.0 (Unreleased)

_Changes Pending_

## Container Images v0.10.0

* Update dependency grafana/alloy to v1.22.0
    * [materialize-monitoring#741](https://github.com/MaterializeInc/materialize-monitoring/pull/741)
    * [`v1.22.0`](https://redirect.github.com/grafana/alloy/releases/tag/v1.22.0)
* Update gcr.io/distroless/base-debian13 Docker digest to 0e48b9b
    * [materialize-monitoring#729](https://github.com/MaterializeInc/materialize-monitoring/pull/729)
* Update gcr.io/distroless/base-debian13 Docker digest to ca90dc2
    * [materialize-monitoring#698](https://github.com/MaterializeInc/materialize-monitoring/pull/698)
* Update debian:13 Docker digest to 9c6e381
    * [materialize-monitoring#696](https://github.com/MaterializeInc/materialize-monitoring/pull/696)

## mzmon-lib (shared library) v0.15.0

* Give recorded series and ALERTS a metric tier of their own
    * [materialize-monitoring#665](https://github.com/MaterializeInc/materialize-monitoring/pull/665)
    * Recorded series and `ALERTS` have metric tiers, so a destination below `minMetricImportance: all` receives them: `ALERTS` and `ext:consensus_up` at `essential`, and the other `ext:consensus_*` series at `recommended`.
        * The metrics a recording rule reads keep their own tier. The Thanos ruler reads them from the bundled Thanos, so keep the `thanos` destination at a tier that includes them. The render warns when it doesn't.
* Keep Cargo.lock in step with workspace version bumps
    * [materialize-monitoring#664](https://github.com/MaterializeInc/materialize-monitoring/pull/664)
* Fold the Karpenter dashboard into Infrastructure Autoscaling
    * [materialize-monitoring#660](https://github.com/MaterializeInc/materialize-monitoring/pull/660)
    * **Breaking:** **Removed:** the Karpenter dashboard, `infra-karpenter` (`mz-mon-infra-karpenter`). Its panels are on Infrastructure Autoscaling (`mz-mon-infra-autoscaling`), as a Karpenter row on Overview, Node Pools, Pending Pods, and Cloud Capacity, and a new Karpenter tab.
        * No deprecation cycle: the dashboards component is pre-1.0, and no environment uses this dashboard yet.
        * A `selected` that names only `infra-karpenter` now matches nothing, which the chart refuses as a likely typo. Listed beside other stems, it is ignored.
        * Unchanged: `mz-mon-infra-autoscaling` keeps its name and folder, and every panel it already had.
    * Karpenter's counters and histograms read over the selected time range, as counts and percentiles, rather than as rates; the Events tab says when each thing happened.
    * Ten Karpenter metrics leave the `extended` metric tier because no panel reads them: `karpenter_cloudprovider_duration_seconds_bucket`, `karpenter_cluster_utilization_percent`, `karpenter_nodes_allocatable`, `karpenter_nodes_current_lifetime_seconds`, `karpenter_scheduler_queue_depth`, `karpenter_scheduler_scheduling_duration_seconds_bucket`, `karpenter_voluntary_disruption_consolidation_timeouts_total`, `karpenter_voluntary_disruption_decisions_total`, `karpenter_voluntary_disruption_eligible_nodes`, and `leader_election_master_status`.
        * A destination filtered at `extended` stops receiving them. The bundled Thanos receives every metric and is unaffected.
* Update Rust crate zip to v9.2.0
    * [materialize-monitoring#659](https://github.com/MaterializeInc/materialize-monitoring/pull/659)
    * [`v9.2.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#920---2026-10-31)
* Add the Materialize Ingress dashboard, and scrape the console
    * [materialize-monitoring#607](https://github.com/MaterializeInc/materialize-monitoring/pull/607)
    * Add the **Materialize Ingress (Balancer, Console)** dashboard (`env-ingress`)
        * Rate, errors, and latency for each hop users take into an environment: the cloud load balancer, balancerd, the console, and environmentd's SQL and HTTP APIs. Installed by default with `materialize-monitoring-dashboards`.
        * The Load Balancer tab draws what AWS, Google Cloud, or Azure reports about the load balancer in front of the environment, when `pipeline.metrics.provider` pulls it. Without a pull, the tab says how to add one.
        * The Balancer tab also shows balancerd's CPU and memory and, where a HorizontalPodAutoscaler scales it, the autoscaler's replicas, targets, and events.
        * balancerd's latency and server-side error panels need Materialize v26.50.0, and every console panel needs v26.49.0. On older versions they say so, and the SQL and HTTP API tab is unaffected. See [Compatibility](https://materializeinc.github.io/materialize-monitoring/reference/compatibility/#materialize-product).
    * Scrape the console's request metrics (`mz_console_*`)
        * A new PodMonitor collects them from each console pod's `internal-http` port. Configure it under `materialize.console.serviceMonitor`, the same shape as `materialize.balancerd.serviceMonitor`.
        * If you upgrade the Materialize operator before an environment, that environment's console scrape fails (`up` is 0) until the environment is upgraded too. Set `materialize.console.serviceMonitor.enabled` to `false` to skip it for that window.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `console` scrape config.
* Alert on draining nodes, graded by what runs on them, with a runbook
    * [materialize-monitoring#640](https://github.com/MaterializeInc/materialize-monitoring/pull/640)
    * New alerts in the default set for draining nodes, meaning nodes that are cordoned or marked for removal by the cluster autoscaler or Karpenter:
        * `materialize-node-draining` (notice, after 10m), `materialize-node-drain-slow` (warning, after 2h), and `materialize-node-drain-stuck` (critical, after 24h), for each environmentd and clusterd pod on a draining node.
        * `node-drain-stuck` (warning, after 24h), for draining nodes that run no environmentd or clusterd. It fires a day into a GKE blue-green upgrade's wait on a node pool that runs no Materialize.
    * A Node drains runbook under Operating > Runbooks covers diagnosing a drain, moving Materialize off a node with a rollout, the GKE, EKS, and AKS node pools, and when to escalate to the node pool's owner. The new alerts link to it.
* Regenerate locks
    * [materialize-monitoring#652](https://github.com/MaterializeInc/materialize-monitoring/pull/652)

## Dashboards (Helm chart) v0.22.0 (Unreleased)

_Changes Pending_

## Dashboards (Helm chart) v0.21.1

* Name the Datadog dashboard files datadog-<stem>.json, unblocking the dashboards release
    * [materialize-monitoring#633](https://github.com/MaterializeInc/materialize-monitoring/pull/633)
    * The Datadog dashboard downloads are named `datadog-<stem>.json`, such as `datadog-env-top.json`, so they no longer share a file name with the Grafana render of the same dashboard.

### Dependencies

* Included mzmon-lib (shared library) @ v0.13.0..v0.14.0

## Container Images v0.9.0

* Update dependency grafana/alloy to v1.21.3
    * [materialize-monitoring#651](https://github.com/MaterializeInc/materialize-monitoring/pull/651)
    * [`v1.21.3`](https://redirect.github.com/grafana/alloy/releases/tag/v1.21.3)
* Update gcr.io/distroless/base-debian13 Docker digest to 075a33d
    * [materialize-monitoring#647](https://github.com/MaterializeInc/materialize-monitoring/pull/647)
* Update debian:13 Docker digest to 2dc419c
    * [materialize-monitoring#646](https://github.com/MaterializeInc/materialize-monitoring/pull/646)

## materialize-monitoring (Helm chart + Terraform module) v1.7.0

* Update grafana Helm Chart to v14.4.0
    * [materialize-monitoring#655](https://github.com/MaterializeInc/materialize-monitoring/pull/655)
    * [`v14.4.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.4.0)
    * [`v14.3.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.3.1)
* Add an s3 log destination for write-once archives
    * [materialize-monitoring#702](https://github.com/MaterializeInc/materialize-monitoring/pull/702)
    * Added the `s3` type to `pipeline.destinations`. It archives logs to an S3 bucket or S3-compatible store through `otelcol.exporter.awss3`, and with Object Lock in compliance mode on the bucket, the archive is write-once. See "Archive logs to write-once storage" in Storing Logs.
    * Added `profiles/s3-worm.values.yaml`, which archives the gateway's logs to an S3 bucket with Object Lock, and a "Log compliance" page in Production best practices.
    * Added the `log-archive-drops` alert (`warning`, in the default set). It fires when an `s3` destination drops log records.
* Turn the secret filter on in the call-home profile
    * [materialize-monitoring#694](https://github.com/MaterializeInc/materialize-monitoring/pull/694)
    * The call-home profile turns the gateway's secret filter on (`pipeline.logging.secretFilter.mode: "on"`), so credentials in log lines are replaced before any copy is stored or sent to Materialize. For what the filter costs, see **Production best practices > Secret filtering**.
    * The chart warns when the `controlPlane` destination sends logs while the secret filter isn't `on`.
* Update prometheus-node-exporter Helm Chart to v5
    * [materialize-monitoring#678](https://github.com/MaterializeInc/materialize-monitoring/pull/678)
    * [`v5.0.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-5.0.0)
* Add secret-filter shadow mode behind a chart value (DEP-313)
    * [materialize-monitoring#690](https://github.com/MaterializeInc/materialize-monitoring/pull/690)
    * New value `pipeline.logging.secretFilter.mode`, `off` (default), `shadow`, or `on`, and a matching Terraform input `secret_filter`. `on` turns the gateway's secret filter on. `shadow` runs it in shadow mode. Shadow mode scans a copy of every log line and stores only the lines the filter would have redacted, already redacted, with the label `secretfilter="shadow"`. Nothing else that's stored changes. Shadow mode stores at most 100 shadow lines per second from each namespace, and they don't count against the gateway's other rate limits. Shadow mode costs the same CPU as turning the filter on, and nothing while it's off. For how to use it, see **Production best practices > Secret filtering**.
    * The `infra-alloy` dashboard's guard-drops panel treats everything the shadow branch drops as deliberate.
* Update alertmanager Helm Chart to v2
    * [materialize-monitoring#466](https://github.com/MaterializeInc/materialize-monitoring/pull/466)
    * [`v2.4.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.4.0)
    * [`v2.3.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.3.2)
    * [`v2.3.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.3.1)
    * [`v2.3.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.3.0)
    * [`v2.2.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.2.0)
    * [`v2.1.4`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.1.4)
    * [`v2.1.3`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.1.3)
    * [`v2.1.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.1.2)
    * [`v2.1.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.1.1)
    * [`v2.1.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.1.0)
    * [`v2.0.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.0.1)
    * [`v2.0.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-2.0.0)
* Add the prometheus destination type and fold prometheusRemoteWrite onto it
    * [materialize-monitoring#692](https://github.com/MaterializeInc/materialize-monitoring/pull/692)
    * Added the `prometheus` type to `pipeline.destinations`. The bundled Thanos Receive is the default entry `thanos`.
    * **Deprecated:** `pipeline.metrics.gateway.destination.prometheusRemoteWrite`. Entries still apply as `prometheus` destinations and warn at render. Move each to `pipeline.destinations.<name>` with `type: prometheus`, with `minMetricImportance` under `metrics`; see "Upgrading from `prometheusRemoteWrite`" in Storing Metrics.
    * The bundled Thanos destination's environment variables are `GATEWAY_THANOS_DEST` and `GATEWAY_THANOS_DEST_METRICS_ALLOWLIST`, replacing `GATEWAY_PROM_DEST_THANOS` and `GATEWAY_UNFILTERED_PROM_METRICS_THANOS`. The gateway rolls once on upgrade.
    * `authType: oauth2` is no longer documented for remote write. It never rendered.
    * The Terraform module's `prometheus_remote_write` writes `pipeline.destinations` entries. Inputs and the credentials Secret are unchanged. Keys `loki`, `googleCloud`, `datadog`, `otlp`, and `destination` are refused, because they would merge into another destination.
* Update loki Helm Chart to v21
    * [materialize-monitoring#668](https://github.com/MaterializeInc/materialize-monitoring/pull/668)
    * [`v21.0.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-21.0.0)
    * [`v20.4.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.4.1)
    * [`v20.4.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.4.0)
    * [`v20.3.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.3.0)
* Update docker.io/kiwigrid/k8s-sidecar Docker tag to v2.14.3
    * [materialize-monitoring#674](https://github.com/MaterializeInc/materialize-monitoring/pull/674)
    * [`v2.14.3`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.14.3)
* Update quay.io/prometheus-operator/prometheus-config-reloader Docker tag to v0.95.1
    * [materialize-monitoring#673](https://github.com/MaterializeInc/materialize-monitoring/pull/673)
* Stop sending UNKNOWN logs in the call-home profile
    * [materialize-monitoring#691](https://github.com/MaterializeInc/materialize-monitoring/pull/691)
    * `profiles/call-home.values.yaml` no longer sends logs whose level the gateway couldn't determine (`UNKNOWN`). Panics are leveled `CRITICAL` and still cross. Set `pipeline.destinations.controlPlane.logs.keepUnknown: true` to send `UNKNOWN` lines again.
* Make the Loki canary find its own lines
    * [materialize-monitoring#688](https://github.com/MaterializeInc/materialize-monitoring/pull/688)
    * The Loki canary reads tenant `loki`, the tenant the gateway writes its lines to, and selects its lines by `namespace` and `container`, filtering on the `pod` structured metadata. Before, it could not find its own lines and reported Loki as broken. If you rename `pipeline.logging.tenancy.staticTenant`, set `loki.lokiCanary.tenant.name` to match; the render refuses a mismatch.
    * If you set `loki.lokiCanary.extraArgs`, restate the selector arguments from the chart's default, as `profiles/mtls.values.yaml` does; the render refuses a canary selecting on labels the gateway doesn't keep.
    * Under `profiles/mtls.values.yaml`, Loki's query frontend proxies live tails to the querier over TLS, and Loki's certificate names `loki-querier`. Live tails, the canary's included, failed with `websocket: bad handshake` before.
* Port the otel exporters to pipeline.destinations
    * [materialize-monitoring#689](https://github.com/MaterializeInc/materialize-monitoring/pull/689)
    * Added the `googleCloud` and `datadog` types to `pipeline.destinations`, and `authType: headers` and `sigv4` to `otlp` destinations. Each destination has its own credentials, metric tier, queue, and log reduction.
    * **Deprecated:** `pipeline.metrics.gateway.destination.otel` and `pipeline.logging.gateway.destination.otel`. They still render as before and warn at render. Replace `otlpExporter`, `googleCloudExporter`, and `datadogExporter` with `pipeline.destinations` entries of type `otlp`, `googleCloud`, and `datadog`; see "Move off the deprecated `otel` block" in Storing Metrics.
    * Fixed `pipeline.metrics.gateway.destination.otel.auth.awsSigv4.roleArn`, which rendered an attribute Alloy refuses at load.
    * The Terraform module's `google_cloud_metrics`, `datadog_metrics`, and `otlp_metrics` write `pipeline.destinations` entries instead of the deprecated block. Inputs and the credentials Secret are unchanged. A Datadog site outside the US now gets its own metrics intake rather than the US one.
    * The `otel-metrics-fanout` and `otlp-metrics-honeycomb` profiles use `pipeline.destinations`.
* Add the call-home profile, shared with BYOC (DEP-124)
    * [materialize-monitoring#686](https://github.com/MaterializeInc/materialize-monitoring/pull/686)
    * Added `profiles/call-home.values.yaml`, the opt-in destination that sends a reduced copy of metrics and logs to Materialize's control plane. It is off unless applied. See the new Call-home page under Operating.
    * Added `logs.keepUnknown` to `pipeline.destinations` entries. It defaults to `true`; set it to `false` to drop entries whose level the gateway couldn't parse.
    * The Alloy gateway mounts the optional Secret `mzmon-alloy-gateway-destination-tls` at `/etc/mzmon/destination-tls`, for a destination that authenticates with a client certificate. The gateway pod template gains this volume, so the gateway rolls once on upgrade.
* Ship the ingest secret-filter rules and a corpus harness on Alloy (DEP-311, DEP-312)
    * [materialize-monitoring#684](https://github.com/MaterializeInc/materialize-monitoring/pull/684)
    * The gateway's ConfigMap carries the secret filter's Gitleaks rules as `secretfilter-ingest.toml`. For what the filter does, how to turn it on, and why it's a backstop rather than the control, see **Production best practices > Secret filtering**. The rules add Materialize-specific patterns to Alloy's defaults: passwords in connection URLs and password fields, `Authorization` headers, presigned-URL signatures, truncated private keys, base64-encoded metadata URLs, and Materialize app passwords. The filter is still off by default; set `pipeline.env.GATEWAY_SECRETFILTER_RATE` and `pipeline.env.GATEWAY_SECRETFILTER_BULK_RATE` to `"1"` to scan.
* Reduce a destination's logs on its own copy (DEP-124)
    * [materialize-monitoring#685](https://github.com/MaterializeInc/materialize-monitoring/pull/685)
    * A destination in `pipeline.destinations` can reduce its own copy of the logs with `logs.selector` (a LogQL stream selector allowlist), `logs.minLevel`, `logs.sampleRate`, and `logs.rateLimit`. Other destinations keep everything. `minLevel` never drops `UNKNOWN`, which is where panics land.
* Add the otlp destination type (DEP-124)
    * [materialize-monitoring#683](https://github.com/MaterializeInc/materialize-monitoring/pull/683)
    * Added the `otlp` type to `pipeline.destinations`. One entry sends logs, metrics, or both over OTLP/HTTP or OTLP/gRPC, with its own credentials, client TLS, metric tier, and queue. Over HTTP, `logs.url` and `metrics.url` give a signal its own endpoint, for backends such as OpenSearch Data Prepper that take only logs.
* Run the ingest secret filter ahead of parsing, off by default (DEP-308)
    * [materialize-monitoring#682](https://github.com/MaterializeInc/materialize-monitoring/pull/682)
    * The gateway runs a secret filter (`loki.secretfilter`) on every log line before it parses the line, in two tiers: `DEBUG` and `TRACE`, and everything else. It ships **off**: every line passes through unscanned and is counted in `loki_secretfilter_entries_bypassed_total`. To scan with Alloy's bundled Gitleaks rules, set `pipeline.env.GATEWAY_SECRETFILTER_RATE` and `pipeline.env.GATEWAY_SECRETFILTER_BULK_RATE` to `"1"`. A found secret becomes `<redacted:RULE_ID>`.
    * The gateway's safety clamp and global rate limit report under `component_id="loki.process.inputPrefilter"` rather than `loki.process.inputProcessor`, so `loki_process_truncated_fields_total` and `loki_process_dropped_lines_total` series for those stages change `component_id`.
    * The gateway's debug tap (`sampleDebug`) no longer receives a raw copy of each pushed line; it still receives every line after processing.
* Add pipeline.destinations, a signal-agnostic destination map (DEP-124)
    * [materialize-monitoring#681](https://github.com/MaterializeInc/materialize-monitoring/pull/681)
    * Added `pipeline.destinations`, a map of named gateway destinations. Each log destination gets its own `loki.write` and queue, and can drop when its queue fills (`queue.blockOnOverflow: false`) instead of holding back the others.
    * The gateway's Loki writer is labeled `loki.write "loki"` instead of `loki.write "destination"`, so its `component_id` changes and the gateway rolls once on upgrade.
    * **Deprecated:** `pipeline.logging.gateway.destination.loki`. Keys set there still apply to `pipeline.destinations.loki` and warn at render. Move each key across, so `pipeline.logging.gateway.destination.loki.url` becomes `pipeline.destinations.loki.url`.
    * `pipeline.destinations.<name>.authType` accepts `none`, `basicAuth`, and `bearer`. The old values reference also listed `oauth2` for the Loki destination, which the gateway never rendered.
* Give recorded series and ALERTS a metric tier of their own
    * [materialize-monitoring#665](https://github.com/MaterializeInc/materialize-monitoring/pull/665)
    * Recorded series and `ALERTS` have metric tiers, so a destination below `minMetricImportance: all` receives them: `ALERTS` and `ext:consensus_up` at `essential`, and the other `ext:consensus_*` series at `recommended`.
        * The metrics a recording rule reads keep their own tier. The Thanos ruler reads them from the bundled Thanos, so keep the `thanos` destination at a tier that includes them. The render warns when it doesn't.
* Run tflint over the Terraform roots in CI
    * [materialize-monitoring#663](https://github.com/MaterializeInc/materialize-monitoring/pull/663)
* Update kube-state-metrics Helm Chart to v9
    * [materialize-monitoring#662](https://github.com/MaterializeInc/materialize-monitoring/pull/662)
    * [`v9.0.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-9.0.0)
* Update alloy Helm Chart to v1.15.0
    * [materialize-monitoring#644](https://github.com/MaterializeInc/materialize-monitoring/pull/644)
    * [`v1.15.0`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.15.0)
    * [`v1.14.4`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.14.4)
* Update ghcr.io/jkroepke/access-log-exporter Docker tag to v1
    * [materialize-monitoring#637](https://github.com/MaterializeInc/materialize-monitoring/pull/637)
    * [`v1.0.1`](https://redirect.github.com/jkroepke/access-log-exporter/compare/v0.5.2...v1.0.1)
    * [`v0.5.2`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.5.2)
    * [`v0.5.1`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.5.1)
    * [`v0.5.0`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.5.0)
* Add the Materialize Ingress dashboard, and scrape the console
    * [materialize-monitoring#607](https://github.com/MaterializeInc/materialize-monitoring/pull/607)
    * Add the **Materialize Ingress (Balancer, Console)** dashboard (`env-ingress`)
        * Rate, errors, and latency for each hop users take into an environment: the cloud load balancer, balancerd, the console, and environmentd's SQL and HTTP APIs. Installed by default with `materialize-monitoring-dashboards`.
        * The Load Balancer tab draws what AWS, Google Cloud, or Azure reports about the load balancer in front of the environment, when `pipeline.metrics.provider` pulls it. Without a pull, the tab says how to add one.
        * The Balancer tab also shows balancerd's CPU and memory and, where a HorizontalPodAutoscaler scales it, the autoscaler's replicas, targets, and events.
        * balancerd's latency and server-side error panels need Materialize v26.50.0, and every console panel needs v26.49.0. On older versions they say so, and the SQL and HTTP API tab is unaffected. See [Compatibility](https://materializeinc.github.io/materialize-monitoring/reference/compatibility/#materialize-product).
    * Scrape the console's request metrics (`mz_console_*`)
        * A new PodMonitor collects them from each console pod's `internal-http` port. Configure it under `materialize.console.serviceMonitor`, the same shape as `materialize.balancerd.serviceMonitor`.
        * If you upgrade the Materialize operator before an environment, that environment's console scrape fails (`up` is 0) until the environment is upgraded too. Set `materialize.console.serviceMonitor.enabled` to `false` to skip it for that window.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `console` scrape config.
* Update Loki to 3.7.9 and its Helm chart to 20.2.2
    * [materialize-monitoring#658](https://github.com/MaterializeInc/materialize-monitoring/pull/658)
    * Loki `3.7.9` fixes an ingester bug where concurrent WAL appends could leave a WAL that Loki can't recover on restart. It also caps the ruler's rule-group API at 5 MiB per request; the chart's largest LogQL rule group is under 4 KB. The rest is dependency and security updates, including Go `1.26.10`.
    * The `loki` chart no longer bundles MinIO, and it rejects any top-level `loki.*` key it doesn't define. If your values set `loki.minio`, remove it. The render names any other key it rejects as `additional properties '…' not allowed`.
    * Upgrading restarts every Loki pod, because the chart drops the `helm.sh/chart` and `app.kubernetes.io/version` labels from its pod templates. Later chart upgrades that change nothing else don't restart Loki.
    * [`v3.7.9`](https://redirect.github.com/grafana/loki/releases/tag/v3.7.9)
    * [`v20.2.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.2.2)
    * [`v20.2.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.2.1)
    * [`v20.2.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.2.0)
    * [`v20.1.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.1.0)
    * [`v20.0.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.0.3)
    * [`v20.0.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.0.2)
    * [`v20.0.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.0.1)
    * [`v20.0.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-20.0.0)
    * [`v19.4.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.4.0)
    * [`v19.3.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.3.0)
    * [`v19.2.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.2.1)
    * [`v19.2.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.2.0)
    * [`v19.1.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.1.1)
    * [`v19.1.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.1.0)
    * [`v19.0.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.0.3)
* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.21.3
    * [materialize-monitoring#656](https://github.com/MaterializeInc/materialize-monitoring/pull/656)
* Bridge kube_mz_environment_info and the active generation from Materialize resources
    * [materialize-monitoring#650](https://github.com/MaterializeInc/materialize-monitoring/pull/650)
    * kube-state-metrics publishes `kube_mz_environment_info` and `kube_mz_environment_active_generation` from each `Materialize` resource:
        * `kube_mz_environment_info` carries `environment_id`, `environment_name`, and `environment_namespace`.
        * `kube_mz_environment_active_generation`'s value is the deployment generation the environment serves, which is also its `generation` label.
        * The kube-state-metrics ClusterRole gains list and watch on `materializes.materialize.cloud`. Turn the metrics off with `kube-state-metrics.customResourceState.enabled: false`.
    * The `metricRelabelings` that rename Materialize pod labels on `kube_pod_labels` match `(.+)`. If you override `kube-state-metrics.prometheus.monitor.http.metricRelabelings`, add `regex: (.+)` to each copy, or `kube_mz_environment_info` loses its `environment_id`.
* Update grafana Helm Chart to v14.3.0
    * [materialize-monitoring#653](https://github.com/MaterializeInc/materialize-monitoring/pull/653)
    * [`v14.3.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.3.0)
* Update docker.io/grafana/grafana Docker tag to v13.3.0
    * [materialize-monitoring#638](https://github.com/MaterializeInc/materialize-monitoring/pull/638)
    * [`v13.3.0`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1330-2026-10-27)
    * [`v13.2.5`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1325-2026-10-27)
* Update grafana Helm Chart to v14.2.0
    * [materialize-monitoring#621](https://github.com/MaterializeInc/materialize-monitoring/pull/621)
    * [`v14.2.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.2.0)
    * [`v14.1.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.1.0)
* Update alloy Helm Chart to v1.14.3
    * [materialize-monitoring#611](https://github.com/MaterializeInc/materialize-monitoring/pull/611)
    * [`v1.14.3`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.14.3)
    * [`v1.14.2`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.14.2)
    * [`v1.14.1`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.14.1)
* Update quay.io/prometheus/alertmanager Docker tag to v0.34.2
    * [materialize-monitoring#623](https://github.com/MaterializeInc/materialize-monitoring/pull/623)
    * [`v0.34.2`](https://redirect.github.com/prometheus/alertmanager/releases/tag/v0.34.2): 0.34.2 / 2026-10-29
* Update kube-state-metrics Helm Chart to v8.8.0
    * [materialize-monitoring#631](https://github.com/MaterializeInc/materialize-monitoring/pull/631)
    * [`v8.8.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-8.8.0)
* Update kube-state-metrics Helm Chart to v8.7.1
    * [materialize-monitoring#622](https://github.com/MaterializeInc/materialize-monitoring/pull/622)
    * [`v8.7.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-8.7.1)
    * [`v8.7.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/kube-state-metrics-8.7.0)
* Update registry.k8s.io/metrics-server/metrics-server Docker tag to v0.9.1
    * [materialize-monitoring#626](https://github.com/MaterializeInc/materialize-monitoring/pull/626)
* Update quay.io/thanos/thanos Docker tag to v0.42.5
    * [materialize-monitoring#616](https://github.com/MaterializeInc/materialize-monitoring/pull/616)
* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.21.2
    * [materialize-monitoring#619](https://github.com/MaterializeInc/materialize-monitoring/pull/619)
* Update prometheus-node-exporter Helm Chart to v4.60.1
    * [materialize-monitoring#615](https://github.com/MaterializeInc/materialize-monitoring/pull/615)
    * [`v4.60.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.60.1)
* Update quay.io/prometheus-operator/prometheus-config-reloader Docker tag to v0.94.2
    * [materialize-monitoring#594](https://github.com/MaterializeInc/materialize-monitoring/pull/594)
* Update thanos Helm Chart to v0.48.0
    * [materialize-monitoring#597](https://github.com/MaterializeInc/materialize-monitoring/pull/597)
    * [`v0.48.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.48.0)
* Scrape balancerd with a PodMonitor
    * [materialize-monitoring#604](https://github.com/MaterializeInc/materialize-monitoring/pull/604)
    * Scrape balancerd's connection metrics (`mz_balancer_*`)
        * A new PodMonitor collects `mz_balancer_*` from each balancerd pod's `internal-http` port. It needs Materialize v26.24.0 or later, which labels balancerd pods `app.kubernetes.io/name: balancerd`.
        * Configure it under `materialize.balancerd.serviceMonitor`, the same shape as `materialize.clusterd.serviceMonitor`. It's on by default; set `enabled: false` to turn it off.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `balancerd` scrape config.

### Dependencies

* <details><summary>Included Pipelines @ v0.12.0..v0.13.0</summary>

    * Stamp the level corpus's Loki line with the push time
        * [materialize-monitoring#693](https://github.com/MaterializeInc/materialize-monitoring/pull/693)
    * Level the gateway's UNKNOWN lines by their shape
        * [materialize-monitoring#687](https://github.com/MaterializeInc/materialize-monitoring/pull/687)
        * Log lines that no parser levels are now leveled by shape where the shape carries one: klog prefixes, a leading level word, HTTP status, journald priority, panics, stack frames, and failure or warning words. On a measured AKS install, `UNKNOWN` fell from about 1.08M to about 17k lines a day. Queries that select `level="UNKNOWN"` match far fewer lines; dashboards that count `WARN` and above count klog `E` lines and keyword errors that were hidden in `UNKNOWN`.
        * The `levelheuristic` structured metadata names the detector that leveled an `UNKNOWN` line, or `none`, in place of `success` and `failed`.
        * The Alloy agent forwards journald's priority to the gateway as `journal_priority`, which the gateway drops after use.
    * Fold the Karpenter dashboard into Infrastructure Autoscaling
        * [materialize-monitoring#660](https://github.com/MaterializeInc/materialize-monitoring/pull/660)
        * **Breaking:** **Removed:** the Karpenter dashboard, `infra-karpenter` (`mz-mon-infra-karpenter`). Its panels are on Infrastructure Autoscaling (`mz-mon-infra-autoscaling`), as a Karpenter row on Overview, Node Pools, Pending Pods, and Cloud Capacity, and a new Karpenter tab.
            * No deprecation cycle: the dashboards component is pre-1.0, and no environment uses this dashboard yet.
            * A `selected` that names only `infra-karpenter` now matches nothing, which the chart refuses as a likely typo. Listed beside other stems, it is ignored.
            * Unchanged: `mz-mon-infra-autoscaling` keeps its name and folder, and every panel it already had.
        * Karpenter's counters and histograms read over the selected time range, as counts and percentiles, rather than as rates; the Events tab says when each thing happened.
        * Ten Karpenter metrics leave the `extended` metric tier because no panel reads them: `karpenter_cloudprovider_duration_seconds_bucket`, `karpenter_cluster_utilization_percent`, `karpenter_nodes_allocatable`, `karpenter_nodes_current_lifetime_seconds`, `karpenter_scheduler_queue_depth`, `karpenter_scheduler_scheduling_duration_seconds_bucket`, `karpenter_voluntary_disruption_consolidation_timeouts_total`, `karpenter_voluntary_disruption_decisions_total`, `karpenter_voluntary_disruption_eligible_nodes`, and `leader_election_master_status`.
            * A destination filtered at `extended` stops receiving them. The bundled Thanos receives every metric and is unaffected.
    * Alert on draining nodes, graded by what runs on them, with a runbook
        * [materialize-monitoring#640](https://github.com/MaterializeInc/materialize-monitoring/pull/640)
        * New alerts in the default set for draining nodes, meaning nodes that are cordoned or marked for removal by the cluster autoscaler or Karpenter:
            * `materialize-node-draining` (notice, after 10m), `materialize-node-drain-slow` (warning, after 2h), and `materialize-node-drain-stuck` (critical, after 24h), for each environmentd and clusterd pod on a draining node.
            * `node-drain-stuck` (warning, after 24h), for draining nodes that run no environmentd or clusterd. It fires a day into a GKE blue-green upgrade's wait on a node pool that runs no Materialize.
        * A Node drains runbook under Operating > Runbooks covers diagnosing a drain, moving Materialize off a node with a rollout, the GKE, EKS, and AKS node pools, and when to escalate to the node pool's owner. The new alerts link to it.
    * Add a GCS section to the persist dashboard, and drop its always-zero storage series
        * [materialize-monitoring#625](https://github.com/MaterializeInc/materialize-monitoring/pull/625)
        * The Materialize Persist dashboard's Object Store Internals tab has a GCS section when the GCS Cloud Monitoring pull is on
            * Live data, objects, and average object size per bucket, their daily change, and the live, noncurrent, and soft-deleted split
        * The Materialize Persist dashboard's Storage tab no longer shows orphaned data or uploads in flight, which Materialize always reported as zero
            * `mz_persist_shard_usage_leaked_bytes` and `mz_persist_shard_usage_not_leaked_not_referenced_bytes` leave the extended metric tier

  </details>

* Included Prometheus Scrapers @ v0.6.0..v0.7.0
* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Update dependency virtualenv to v21.14.13 [SECURITY]
        * [materialize-monitoring#695](https://github.com/MaterializeInc/materialize-monitoring/pull/695)
        * [`v21.14.13`](https://redirect.github.com/pypa/virtualenv/releases/tag/21.14.13)
    * Type loki.secretfilter and stage.luhn in the pipeline schema (DEP-307)
        * [materialize-monitoring#680](https://github.com/MaterializeInc/materialize-monitoring/pull/680)
        * The Alloy pipeline schema types the `loki.secretfilter` component and the `stage.luhn` stage of `loki.process`. `loki.secretfilter` requires a non-empty `redact_with`, and refuses `$SECRET_HASH` in it and `redact_percent`.
    * Update Rust crate zip to v9.3.0
        * [materialize-monitoring#671](https://github.com/MaterializeInc/materialize-monitoring/pull/671)
        * [`v9.3.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#930---2026-11-03)
        * [`v9.2.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#923---2026-11-03)
        * [`v9.2.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#922---2026-11-01)
    * Update Rust crate zip to v9.2.1
        * [materialize-monitoring#661](https://github.com/MaterializeInc/materialize-monitoring/pull/661)
        * [`v9.2.1`](https://redirect.github.com/zip-rs/zip2/releases/tag/v9.2.1)
    * Release mzmon-lib (shared library) v0.15.0
        * [materialize-monitoring#654](https://github.com/MaterializeInc/materialize-monitoring/pull/654)
    * Keep Cargo.lock in step with workspace version bumps
        * [materialize-monitoring#664](https://github.com/MaterializeInc/materialize-monitoring/pull/664)
    * Update Rust crate zip to v9.2.0
        * [materialize-monitoring#659](https://github.com/MaterializeInc/materialize-monitoring/pull/659)
        * [`v9.2.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#920---2026-10-31)
    * Regenerate locks
        * [materialize-monitoring#652](https://github.com/MaterializeInc/materialize-monitoring/pull/652)
    * Release mzmon-lib (shared library) v0.14.0
        * [materialize-monitoring#532](https://github.com/MaterializeInc/materialize-monitoring/pull/532)
    * Name the Datadog dashboard files datadog-<stem>.json, unblocking the dashboards release
        * [materialize-monitoring#633](https://github.com/MaterializeInc/materialize-monitoring/pull/633)
        * The Datadog dashboard downloads are named `datadog-<stem>.json`, such as `datadog-env-top.json`, so they no longer share a file name with the Grafana render of the same dashboard.
    * Datadog dashboards: port every env-top panel, with a parity ledger
        * [materialize-monitoring#630](https://github.com/MaterializeInc/materialize-monitoring/pull/630)
        * Datadog: `env-top`, the Materialize Environment Overview, holds the Grafana dashboard's panels, downloadable as JSON from the Available Dashboards page
            * Environment, namespace, cluster, and replica template variables. Pick one environment and the namespace it runs in: environments reuse cluster and replica ids, and the Kubernetes panels read the namespace.
            * The peek and Iceberg commit latency panels need percentiles enabled for their metrics in Datadog.
            * The Datadog dashboards page lists the panels it draws differently from Grafana or leaves out, such as the alert panels.
    * Build dev dependencies without debug info
        * [materialize-monitoring#632](https://github.com/MaterializeInc/materialize-monitoring/pull/632)
    * Update Rust crate jsonschema to 0.60.0
        * [materialize-monitoring#627](https://github.com/MaterializeInc/materialize-monitoring/pull/627)
        * [`v0.60.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0601---2026-10-23)
        * [`v0.60.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0600---2026-10-22)
    * Update Rust crate zip to v9 [SECURITY]
        * [materialize-monitoring#620](https://github.com/MaterializeInc/materialize-monitoring/pull/620)
        * [`v9.0.5`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#905---2026-10-17)
        * [`v9.0.4`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#904---2026-10-16)
        * [`v9.0.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#903---2026-10-13)
        * [`v9.0.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#902---2026-10-11)
        * [`v9.0.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#901---2026-10-10)
        * [`v9.0.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#900---2026-10-08)
    * Datadog dashboards: split widget queries into bare queries and formulas
        * [materialize-monitoring#624](https://github.com/MaterializeInc/materialize-monitoring/pull/624)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#603](https://github.com/MaterializeInc/materialize-monitoring/pull/603)
    * Datadog dashboards: the build machinery and an env-top preview
        * [materialize-monitoring#587](https://github.com/MaterializeInc/materialize-monitoring/pull/587)
        * Datadog: a preview of the Materialize Environment Overview (`env-top`), with its cluster and replica counts, downloadable as JSON from the Available Dashboards page. Import it through Datadog's API or Terraform's `datadog_dashboard_json`, and pick one environment, because the counts merge environments when several are selected.

  </details>

## Prometheus Scrapers v0.6.0

* Add the Materialize Ingress dashboard, and scrape the console
    * [materialize-monitoring#607](https://github.com/MaterializeInc/materialize-monitoring/pull/607)
    * Add the **Materialize Ingress (Balancer, Console)** dashboard (`env-ingress`)
        * Rate, errors, and latency for each hop users take into an environment: the cloud load balancer, balancerd, the console, and environmentd's SQL and HTTP APIs. Installed by default with `materialize-monitoring-dashboards`.
        * The Load Balancer tab draws what AWS, Google Cloud, or Azure reports about the load balancer in front of the environment, when `pipeline.metrics.provider` pulls it. Without a pull, the tab says how to add one.
        * The Balancer tab also shows balancerd's CPU and memory and, where a HorizontalPodAutoscaler scales it, the autoscaler's replicas, targets, and events.
        * balancerd's latency and server-side error panels need Materialize v26.50.0, and every console panel needs v26.49.0. On older versions they say so, and the SQL and HTTP API tab is unaffected. See [Compatibility](https://materializeinc.github.io/materialize-monitoring/reference/compatibility/#materialize-product).
    * Scrape the console's request metrics (`mz_console_*`)
        * A new PodMonitor collects them from each console pod's `internal-http` port. Configure it under `materialize.console.serviceMonitor`, the same shape as `materialize.balancerd.serviceMonitor`.
        * If you upgrade the Materialize operator before an environment, that environment's console scrape fails (`up` is 0) until the environment is upgraded too. Set `materialize.console.serviceMonitor.enabled` to `false` to skip it for that window.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `console` scrape config.
* Scrape balancerd with a PodMonitor
    * [materialize-monitoring#604](https://github.com/MaterializeInc/materialize-monitoring/pull/604)
    * Scrape balancerd's connection metrics (`mz_balancer_*`)
        * A new PodMonitor collects `mz_balancer_*` from each balancerd pod's `internal-http` port. It needs Materialize v26.24.0 or later, which labels balancerd pods `app.kubernetes.io/name: balancerd`.
        * Configure it under `materialize.balancerd.serviceMonitor`, the same shape as `materialize.clusterd.serviceMonitor`. It's on by default; set `enabled: false` to turn it off.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `balancerd` scrape config.

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Release mzmon-lib (shared library) v0.15.0
        * [materialize-monitoring#654](https://github.com/MaterializeInc/materialize-monitoring/pull/654)
    * Give recorded series and ALERTS a metric tier of their own
        * [materialize-monitoring#665](https://github.com/MaterializeInc/materialize-monitoring/pull/665)
        * Recorded series and `ALERTS` have metric tiers, so a destination below `minMetricImportance: all` receives them: `ALERTS` and `ext:consensus_up` at `essential`, and the other `ext:consensus_*` series at `recommended`.
            * The metrics a recording rule reads keep their own tier. The Thanos ruler reads them from the bundled Thanos, so keep the `thanos` destination at a tier that includes them. The render warns when it doesn't.
    * Keep Cargo.lock in step with workspace version bumps
        * [materialize-monitoring#664](https://github.com/MaterializeInc/materialize-monitoring/pull/664)
    * Fold the Karpenter dashboard into Infrastructure Autoscaling
        * [materialize-monitoring#660](https://github.com/MaterializeInc/materialize-monitoring/pull/660)
        * **Breaking:** **Removed:** the Karpenter dashboard, `infra-karpenter` (`mz-mon-infra-karpenter`). Its panels are on Infrastructure Autoscaling (`mz-mon-infra-autoscaling`), as a Karpenter row on Overview, Node Pools, Pending Pods, and Cloud Capacity, and a new Karpenter tab.
            * No deprecation cycle: the dashboards component is pre-1.0, and no environment uses this dashboard yet.
            * A `selected` that names only `infra-karpenter` now matches nothing, which the chart refuses as a likely typo. Listed beside other stems, it is ignored.
            * Unchanged: `mz-mon-infra-autoscaling` keeps its name and folder, and every panel it already had.
        * Karpenter's counters and histograms read over the selected time range, as counts and percentiles, rather than as rates; the Events tab says when each thing happened.
        * Ten Karpenter metrics leave the `extended` metric tier because no panel reads them: `karpenter_cloudprovider_duration_seconds_bucket`, `karpenter_cluster_utilization_percent`, `karpenter_nodes_allocatable`, `karpenter_nodes_current_lifetime_seconds`, `karpenter_scheduler_queue_depth`, `karpenter_scheduler_scheduling_duration_seconds_bucket`, `karpenter_voluntary_disruption_consolidation_timeouts_total`, `karpenter_voluntary_disruption_decisions_total`, `karpenter_voluntary_disruption_eligible_nodes`, and `leader_election_master_status`.
            * A destination filtered at `extended` stops receiving them. The bundled Thanos receives every metric and is unaffected.
    * Update Rust crate zip to v9.2.0
        * [materialize-monitoring#659](https://github.com/MaterializeInc/materialize-monitoring/pull/659)
        * [`v9.2.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#920---2026-10-31)
    * Alert on draining nodes, graded by what runs on them, with a runbook
        * [materialize-monitoring#640](https://github.com/MaterializeInc/materialize-monitoring/pull/640)
        * New alerts in the default set for draining nodes, meaning nodes that are cordoned or marked for removal by the cluster autoscaler or Karpenter:
            * `materialize-node-draining` (notice, after 10m), `materialize-node-drain-slow` (warning, after 2h), and `materialize-node-drain-stuck` (critical, after 24h), for each environmentd and clusterd pod on a draining node.
            * `node-drain-stuck` (warning, after 24h), for draining nodes that run no environmentd or clusterd. It fires a day into a GKE blue-green upgrade's wait on a node pool that runs no Materialize.
        * A Node drains runbook under Operating > Runbooks covers diagnosing a drain, moving Materialize off a node with a rollout, the GKE, EKS, and AKS node pools, and when to escalate to the node pool's owner. The new alerts link to it.
    * Regenerate locks
        * [materialize-monitoring#652](https://github.com/MaterializeInc/materialize-monitoring/pull/652)
    * Release mzmon-lib (shared library) v0.14.0
        * [materialize-monitoring#532](https://github.com/MaterializeInc/materialize-monitoring/pull/532)
    * Name the Datadog dashboard files datadog-<stem>.json, unblocking the dashboards release
        * [materialize-monitoring#633](https://github.com/MaterializeInc/materialize-monitoring/pull/633)
        * The Datadog dashboard downloads are named `datadog-<stem>.json`, such as `datadog-env-top.json`, so they no longer share a file name with the Grafana render of the same dashboard.
    * Datadog dashboards: port every env-top panel, with a parity ledger
        * [materialize-monitoring#630](https://github.com/MaterializeInc/materialize-monitoring/pull/630)
        * Datadog: `env-top`, the Materialize Environment Overview, holds the Grafana dashboard's panels, downloadable as JSON from the Available Dashboards page
            * Environment, namespace, cluster, and replica template variables. Pick one environment and the namespace it runs in: environments reuse cluster and replica ids, and the Kubernetes panels read the namespace.
            * The peek and Iceberg commit latency panels need percentiles enabled for their metrics in Datadog.
            * The Datadog dashboards page lists the panels it draws differently from Grafana or leaves out, such as the alert panels.
    * Build dev dependencies without debug info
        * [materialize-monitoring#632](https://github.com/MaterializeInc/materialize-monitoring/pull/632)
    * Update Rust crate jsonschema to 0.60.0
        * [materialize-monitoring#627](https://github.com/MaterializeInc/materialize-monitoring/pull/627)
        * [`v0.60.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0601---2026-10-23)
        * [`v0.60.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0600---2026-10-22)
    * Update Rust crate zip to v9 [SECURITY]
        * [materialize-monitoring#620](https://github.com/MaterializeInc/materialize-monitoring/pull/620)
        * [`v9.0.5`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#905---2026-10-17)
        * [`v9.0.4`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#904---2026-10-16)
        * [`v9.0.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#903---2026-10-13)
        * [`v9.0.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#902---2026-10-11)
        * [`v9.0.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#901---2026-10-10)
        * [`v9.0.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#900---2026-10-08)
    * Add a GCS section to the persist dashboard, and drop its always-zero storage series
        * [materialize-monitoring#625](https://github.com/MaterializeInc/materialize-monitoring/pull/625)
        * The Materialize Persist dashboard's Object Store Internals tab has a GCS section when the GCS Cloud Monitoring pull is on
            * Live data, objects, and average object size per bucket, their daily change, and the live, noncurrent, and soft-deleted split
        * The Materialize Persist dashboard's Storage tab no longer shows orphaned data or uploads in flight, which Materialize always reported as zero
            * `mz_persist_shard_usage_leaked_bytes` and `mz_persist_shard_usage_not_leaked_not_referenced_bytes` leave the extended metric tier
    * Datadog dashboards: split widget queries into bare queries and formulas
        * [materialize-monitoring#624](https://github.com/MaterializeInc/materialize-monitoring/pull/624)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#603](https://github.com/MaterializeInc/materialize-monitoring/pull/603)
    * Datadog dashboards: the build machinery and an env-top preview
        * [materialize-monitoring#587](https://github.com/MaterializeInc/materialize-monitoring/pull/587)
        * Datadog: a preview of the Materialize Environment Overview (`env-top`), with its cluster and replica counts, downloadable as JSON from the Available Dashboards page. Import it through Datadog's API or Terraform's `datadog_dashboard_json`, and pick one environment, because the counts merge environments when several are selected.

  </details>

## Dashboards (Helm chart) v0.21.0

* Datadog dashboards: port every env-top panel, with a parity ledger
    * [materialize-monitoring#630](https://github.com/MaterializeInc/materialize-monitoring/pull/630)
    * Datadog: `env-top`, the Materialize Environment Overview, holds the Grafana dashboard's panels, downloadable as JSON from the Available Dashboards page
        * Environment, namespace, cluster, and replica template variables. Pick one environment and the namespace it runs in: environments reuse cluster and replica ids, and the Kubernetes panels read the namespace.
        * The peek and Iceberg commit latency panels need percentiles enabled for their metrics in Datadog.
        * The Datadog dashboards page lists the panels it draws differently from Grafana or leaves out, such as the alert panels.
* Add a GCS section to the persist dashboard, and drop its always-zero storage series
    * [materialize-monitoring#625](https://github.com/MaterializeInc/materialize-monitoring/pull/625)
    * The Materialize Persist dashboard's Object Store Internals tab has a GCS section when the GCS Cloud Monitoring pull is on
        * Live data, objects, and average object size per bucket, their daily change, and the live, noncurrent, and soft-deleted split
    * The Materialize Persist dashboard's Storage tab no longer shows orphaned data or uploads in flight, which Materialize always reported as zero
        * `mz_persist_shard_usage_leaked_bytes` and `mz_persist_shard_usage_not_leaked_not_referenced_bytes` leave the extended metric tier
* Datadog dashboards: split widget queries into bare queries and formulas
    * [materialize-monitoring#624](https://github.com/MaterializeInc/materialize-monitoring/pull/624)
* Datadog dashboards: the build machinery and an env-top preview
    * [materialize-monitoring#587](https://github.com/MaterializeInc/materialize-monitoring/pull/587)
    * Datadog: a preview of the Materialize Environment Overview (`env-top`), with its cluster and replica counts, downloadable as JSON from the Available Dashboards page. Import it through Datadog's API or Terraform's `datadog_dashboard_json`, and pick one environment, because the counts merge environments when several are selected.

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Build dev dependencies without debug info
        * [materialize-monitoring#632](https://github.com/MaterializeInc/materialize-monitoring/pull/632)
    * Update Rust crate jsonschema to 0.60.0
        * [materialize-monitoring#627](https://github.com/MaterializeInc/materialize-monitoring/pull/627)
        * [`v0.60.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0601---2026-10-23)
        * [`v0.60.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0600---2026-10-22)
    * Update Rust crate zip to v9 [SECURITY]
        * [materialize-monitoring#620](https://github.com/MaterializeInc/materialize-monitoring/pull/620)
        * [`v9.0.5`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#905---2026-10-17)
        * [`v9.0.4`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#904---2026-10-16)
        * [`v9.0.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#903---2026-10-13)
        * [`v9.0.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#902---2026-10-11)
        * [`v9.0.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#901---2026-10-10)
        * [`v9.0.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#900---2026-10-08)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#603](https://github.com/MaterializeInc/materialize-monitoring/pull/603)
    * Render canonical label names from labels.yaml in the Materialize monitors (DEP-421)
        * [materialize-monitoring#582](https://github.com/MaterializeInc/materialize-monitoring/pull/582)
        * The Materialize PodMonitors, and the classic and Google Cloud Managed Prometheus scrape configs, add canonical label names beside the labels Materialize emits: `cluster_id`, `replica_id`, `cluster_name`, `cluster_size`, `replica_name`, `replica_size`, `object_name`, `object_type`, `collection_id` and `shard_id`. Each is copied only where it's absent, so it adds no series. [Canonical label names](https://materializeinc.github.io/materialize-monitoring/metrics/scraping/#canonical-labels) lists where each comes from.
        * **Deprecated:** the labels they're copied from. Both names stay on every series for at least 30 days after this release; move queries and alert routes to the canonical names.
            * `instance_id`, `compute_instance`, `compute_cluster_id` and `cluster_environmentd_materialize_cloud_cluster_id` are `cluster_id`
            * `compute_replica_id` and `cluster_environmentd_materialize_cloud_replica_id` are `replica_id`
            * `compute_cluster_name`, and `name` on `mz_cluster_info`, are `cluster_name`; `size` on `mz_cluster_info` is `cluster_size`
            * `name` and `size` on `mz_replica_info` are `replica_name` and `replica_size`
            * `name` and `type` on `mz_object_info` are `object_name` and `object_type`
            * `global_id` is `collection_id`, and `shard` is `shard_id`
        * If you replace `materialize.environmentd.serviceMonitor.metricEndpoints`, `materialize.environmentdSQL.serviceMonitor.metricEndpoints`, `materialize.clusterd.serviceMonitor.metricEndpoints` or `materialize-operator.serviceMonitor.metricEndpoints`, restate the default `metricRelabelings`, or those series lack the canonical labels.

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.6.0

* Render canonical label names from labels.yaml in the Materialize monitors (DEP-421)
    * [materialize-monitoring#582](https://github.com/MaterializeInc/materialize-monitoring/pull/582)
    * The Materialize PodMonitors, and the classic and Google Cloud Managed Prometheus scrape configs, add canonical label names beside the labels Materialize emits: `cluster_id`, `replica_id`, `cluster_name`, `cluster_size`, `replica_name`, `replica_size`, `object_name`, `object_type`, `collection_id` and `shard_id`. Each is copied only where it's absent, so it adds no series. [Canonical label names](https://materializeinc.github.io/materialize-monitoring/metrics/scraping/#canonical-labels) lists where each comes from.
    * **Deprecated:** the labels they're copied from. Both names stay on every series for at least 30 days after this release; move queries and alert routes to the canonical names.
        * `instance_id`, `compute_instance`, `compute_cluster_id` and `cluster_environmentd_materialize_cloud_cluster_id` are `cluster_id`
        * `compute_replica_id` and `cluster_environmentd_materialize_cloud_replica_id` are `replica_id`
        * `compute_cluster_name`, and `name` on `mz_cluster_info`, are `cluster_name`; `size` on `mz_cluster_info` is `cluster_size`
        * `name` and `size` on `mz_replica_info` are `replica_name` and `replica_size`
        * `name` and `type` on `mz_object_info` are `object_name` and `object_type`
        * `global_id` is `collection_id`, and `shard` is `shard_id`
    * If you replace `materialize.environmentd.serviceMonitor.metricEndpoints`, `materialize.environmentdSQL.serviceMonitor.metricEndpoints`, `materialize.clusterd.serviceMonitor.metricEndpoints` or `materialize-operator.serviceMonitor.metricEndpoints`, restate the default `metricRelabelings`, or those series lack the canonical labels.
* Split the dashboards chart into one chart per Grafana folder
    * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
    * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
        * The Terraform module installs all three, with no variable changes.
        * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
        * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
        * Dashboard UIDs, titles, and links don't change.
* Update alloy Helm Chart to v1.14.0
    * [materialize-monitoring#590](https://github.com/MaterializeInc/materialize-monitoring/pull/590)
    * [`v1.14.0`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.14.0)
* Update thanos Helm Chart to v0.47.3
    * [materialize-monitoring#589](https://github.com/MaterializeInc/materialize-monitoring/pull/589)
    * [`v0.47.3`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.47.3)
* Production best practices: order the checklist by consequence
    * [materialize-monitoring#584](https://github.com/MaterializeInc/materialize-monitoring/pull/584)
* Update loki Helm Chart to v19
    * [materialize-monitoring#579](https://github.com/MaterializeInc/materialize-monitoring/pull/579)
    * [`v19.0.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.0.2)
    * [`v19.0.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.0.1)
    * [`v19.0.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-19.0.0)
    * [`v18.17.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.17.1)
    * [`v18.17.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.17.0)
    * [`v18.16.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.16.2)
    * [`v18.16.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.16.1)
    * [`v18.16.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.16.0)
* Add adhoc, s3-compatible and no-storage-class profiles
    * [materialize-monitoring#558](https://github.com/MaterializeInc/materialize-monitoring/pull/558)
    * New profiles: `adhoc` (the whole stack, single replica, no volumes, for troubleshooting), `s3-compatible` (Ceph RGW, MinIO, or rustfs with static keys from Secrets), and `no-storage-class` (`emptyDir` in place of every PVC, Grafana's included).
    * The install NOTES give the dashboards chart's OCI address in place of a `<repo>` placeholder.
* Update docker.io/nginxinc/nginx-unprivileged Docker tag to v1.31.7
    * [materialize-monitoring#562](https://github.com/MaterializeInc/materialize-monitoring/pull/562)

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.5.0..v0.6.0
* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Lock file maintenance (pep621)
        * [materialize-monitoring#592](https://github.com/MaterializeInc/materialize-monitoring/pull/592)
    * Update dependency uv_build to >=0.13,<0.14
        * [materialize-monitoring#527](https://github.com/MaterializeInc/materialize-monitoring/pull/527)
        * [`v0.13.1`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0131)
        * [`v0.13.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0130)
    * Update Rust crate jsonschema to 0.59.0
        * [materialize-monitoring#578](https://github.com/MaterializeInc/materialize-monitoring/pull/578)
        * [`v0.59.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0590---2026-10-16)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.5.0

* Find GCP load balancers by their VPC network
    * [materialize-monitoring#571](https://github.com/MaterializeInc/materialize-monitoring/pull/571)
    * `pipeline.metrics.provider.gcp.loadBalancing.networks` lists VPC networks whose passthrough load balancers to pull, external or internal, beside the forwarding rules in `forwardingRules`. A rule either list names is pulled. Use it for a rule that cannot be named beforehand, such as one GKE makes for a Service the same release creates. On a network that holds only the cluster, as the Terraform wrappers create it, that is the cluster's load balancers and nothing else.
* Add a noop profile, and let the Grafana resource be turned off
    * [materialize-monitoring#572](https://github.com/MaterializeInc/materialize-monitoring/pull/572)
    * Turn off the chart's `Grafana` resource, and install a release that creates nothing
        * `connections.grafana.enabled` (default `true`): set it to `false` and the chart creates no `Grafana` resource in any `connections.grafana.mode`. Use it when no grafana-operator acts on the release, or when `dashboards.config.grafana.manifest.instanceSelector` points the folders and datasources at a `Grafana` resource you manage.
        * With `connections.grafana.enabled: false`, the chart refuses to render folders or datasources that still select its own instance. Turn them off, or set `dashboards.config.grafana.manifest.instanceSelector`.
        * `profiles/noop.values.yaml`: a release that creates no resources. Install with it first, then turn components on over it one tag at a time. The `materialize-monitoring-crds` chart is unaffected.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Lock file maintenance (cargo)
        * [materialize-monitoring#567](https://github.com/MaterializeInc/materialize-monitoring/pull/567)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#568](https://github.com/MaterializeInc/materialize-monitoring/pull/568)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.4.0

* Pull load balancer and NAT gateway metrics, and fill infra-net's Cloud Networking tab
    * [materialize-monitoring#552](https://github.com/MaterializeInc/materialize-monitoring/pull/552)
    * Six new cloud provider pulls cover the load balancers in front of the cluster and the NAT gateways its traffic leaves through. Each is off until resources are listed.
        * `pipeline.metrics.provider.cloudwatch.nlb.loadBalancers`: Network Load Balancers, each as `arn` with its `targetGroups`, for open and new connections, bytes, resets by sender, and healthy and unhealthy targets. An ARN or its CloudWatch form, such as `net/<name>/<id>`, is accepted; Application Load Balancers are refused.
        * `pipeline.metrics.provider.cloudwatch.natGateway.ids`: NAT gateway IDs, for port allocation errors, dropped packets, idle timeouts, and connections.
        * `pipeline.metrics.provider.gcp.loadBalancing.forwardingRules`: passthrough load balancer forwarding rules, external or internal, for packets and bytes in each direction.
        * `pipeline.metrics.provider.gcp.cloudNat.gateways`: Cloud NAT gateway names, for allocation failures, per-VM port use, open connections, and dropped packets by reason.
        * `pipeline.metrics.provider.azure.loadBalancer.clusters`: AKS cluster names, whose `kubernetes` and `kubernetes-internal` load balancers are pulled for data path availability, backend health probes, bytes, and new connections.
        * `pipeline.metrics.provider.azure.natGateway.names`: NAT gateway names, for data path availability, SNAT connections attempted and failed, and dropped packets.
    * The AWS pulls need only `cloudwatch:GetMetricStatistics`, and the GCP pulls only `roles/monitoring.viewer`, which the existing pulls already use. On Azure, the identity needs Monitoring Reader on the AKS cluster's node resource group and on each NAT gateway.
    * Series from the new pulls carry a `provider_pull` label, `up` included. Series from the existing pulls are unchanged.
    * The new families are tiered by each provider's `metricImportance`, like the existing provider families.
    * Infrastructure Networking's Cloud Networking tab draws the new pulls: target and backend health, connections, resets, traffic, and NAT port exhaustion. Each row renders only where its pull runs, with a note on how to turn on the rest. The two placeholder rows are gone.
* Update grafana monorepo
    * [materialize-monitoring#531](https://github.com/MaterializeInc/materialize-monitoring/pull/531)
    * [`v13.2.4`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1324-2026-10-13)
    * [`v14.0.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.0.1)
* Truncate oversized log lines and add a development alert tier
    * [materialize-monitoring#549](https://github.com/MaterializeInc/materialize-monitoring/pull/549)
    * Oversized log lines are cut rather than dropped, and the cut line ends in a suffix that names the rule: `[TRUNCATED:SAFETYCLAMP]`, `[TRUNCATED:LINE]`, or `[TRUNCATED:FIELDS]`.
        * The agent and the gateway clamp every line to `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`). The gateway then cuts lines to `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), with a fixed `250KiB` backstop. Set either variable in `pipeline.env`, with a unit such as `512KiB`; a bare number stops Alloy from loading its configuration.
        * The gateway cuts label values to `2KiB` and structured metadata to a per-entry budget: `512B` for each key it sets, `16KiB` for `msg` and for keys a Loki push client sends, and `16KiB` held back for a push client's own structured metadata. Entries then fit Loki's default limits rather than being refused, as long as a push client's own structured metadata stays under `16KiB`.
        * A clamped JSON or logfmt line no longer parses, so it reaches Loki without its extracted fields.
    * `loki_process_dropped_lines_total` no longer reports the `too large` reason. Cuts count in `loki_process_truncated_fields_total`, labeled by `field`, which the default metric tier keeps.
    * Alloy Meta Monitoring: the **Truncated Lines** panel counts those cuts by `field`, beside the agents' CRI reassembly cuts.
    * Alerts can carry `audience: development`, for conditions the stack has already contained that the people who write the software can remove. An extra route on `audience="development"` sends them to a development channel, and `rules.overrides` accepts the value.
        * `oversized-log-lines` (`severity: notice`, not in the default set) fires when Alloy cut a log line in the past hour. Select it with `rules.selected`.
* postgres-exporter: log at warn, and note Azure's pg_monitor
    * [materialize-monitoring#546](https://github.com/MaterializeInc/materialize-monitoring/pull/546)
    * The postgres-exporter logs at `warn` by default (`postgres-exporter.config.logLevel`). Set it to `info` to see each probe's connection again.
* Update grafana Helm Chart to v14
    * [materialize-monitoring#544](https://github.com/MaterializeInc/materialize-monitoring/pull/544)
    * [`v14.0.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-14.0.0)
    * [`v13.7.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-13.7.0)

### Dependencies

* <details><summary>Included Pipelines @ v0.12.0..v0.13.0</summary>

    * Lead the Loki, Alloy and environment overviews with firing alerts
        * [materialize-monitoring#551](https://github.com/MaterializeInc/materialize-monitoring/pull/551)
        * Loki Meta Monitoring, Alloy Meta Monitoring, and the Summary tab of Materialize Environment Overview now count the alerts firing about their subject, and list every alert firing or pending in an **Alerts** row. Each alert's name links to its entry under Common Alerts.
        * An alert count shows the current value. It reads zero only while the Thanos ruler, and every Loki rule group where a Loki ruler runs, are being evaluated and written back. Otherwise it's empty.
        * The `recommended` metric tier adds `loki_prometheus_rule_group_last_evaluation_timestamp_seconds`, `loki_prometheus_rule_group_interval_seconds`, `loki_ruler_wal_prometheus_remote_storage_highest_timestamp_in_seconds`, and `loki_ruler_wal_prometheus_remote_storage_queue_highest_sent_timestamp_seconds`.
    * alerts: count memory-limiter exits as replica oom kills
        * [materialize-monitoring#555](https://github.com/MaterializeInc/materialize-monitoring/pull/555)
        * `cluster-replica-oomkilled` now also fires when clusterd's memory limiter kills a user cluster replica (exit code 167), not only on a kernel OOM kill. Expect it to fire more often on clusters with swap enabled.

  </details>

* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Update Rust crate rustls to v0.23.46
        * [materialize-monitoring#560](https://github.com/MaterializeInc/materialize-monitoring/pull/560)
    * Update Rust crate tokio to v1.53.3
        * [materialize-monitoring#557](https://github.com/MaterializeInc/materialize-monitoring/pull/557)
        * [`v1.53.3`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.3): Tokio v1.53.3
    * Update Rust crate serde-saphyr to v2
        * [materialize-monitoring#553](https://github.com/MaterializeInc/materialize-monitoring/pull/553)
        * [`v2.0.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#200-Unreleased)

  </details>

## Container Images v0.8.0

* Update dependency grafana/alloy to v1.21.2
    * [materialize-monitoring#614](https://github.com/MaterializeInc/materialize-monitoring/pull/614)
    * [`v1.21.2`](https://redirect.github.com/grafana/alloy/releases/tag/v1.21.2)
    * [`v1.21.1`](https://redirect.github.com/grafana/alloy/releases/tag/v1.21.1)
* Update debian:13 Docker digest to 4c25275
    * [materialize-monitoring#600](https://github.com/MaterializeInc/materialize-monitoring/pull/600)
* Update gcr.io/distroless/base-debian13 Docker digest to f5e9519
    * [materialize-monitoring#599](https://github.com/MaterializeInc/materialize-monitoring/pull/599)
* Update dependency grafana/alloy to v1.21.0
    * [materialize-monitoring#591](https://github.com/MaterializeInc/materialize-monitoring/pull/591)
    * [`v1.21.0`](https://redirect.github.com/grafana/alloy/releases/tag/v1.21.0)
* Update gcr.io/distroless/base-debian13 Docker digest to 44a80dc
    * [materialize-monitoring#575](https://github.com/MaterializeInc/materialize-monitoring/pull/575)

## Dashboards (Helm chart) v0.20.0

* Split the dashboards chart into one chart per Grafana folder
    * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
    * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
        * The Terraform module installs all three, with no variable changes.
        * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
        * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
        * Dashboard UIDs, titles, and links don't change.
* Validate the Datadog translations and translate the rest of the registry
    * [materialize-monitoring#586](https://github.com/MaterializeInc/materialize-monitoring/pull/586)
    * The Datadog form of every registry query on Common Queries is validated against a live Datadog organization
        * Counter rates read `.as_rate().rollup(sum, 60)`. `.as_rate()` alone overstates a rate on short time ranges by the scrape interval over 10 seconds.
        * Prometheus `job` and `instance` labels are `service` and `service.instance.id` in Datadog, and tag values are lowercase.
        * Percentile queries (`p50:`, `p99:`) need percentiles enabled for their metric in Datadog.
        * The `ALERTS` panels have no Datadog form.
* Design doc: Datadog dashboards from the query registry
    * [materialize-monitoring#577](https://github.com/MaterializeInc/materialize-monitoring/pull/577)
* Find GCP load balancers by their VPC network
    * [materialize-monitoring#571](https://github.com/MaterializeInc/materialize-monitoring/pull/571)
    * `pipeline.metrics.provider.gcp.loadBalancing.networks` lists VPC networks whose passthrough load balancers to pull, external or internal, beside the forwarding rules in `forwardingRules`. A rule either list names is pulled. Use it for a rule that cannot be named beforehand, such as one GKE makes for a Service the same release creates. On a network that holds only the cluster, as the Terraform wrappers create it, that is the cluster's load balancers and nothing else.
* Pull load balancer and NAT gateway metrics, and fill infra-net's Cloud Networking tab
    * [materialize-monitoring#552](https://github.com/MaterializeInc/materialize-monitoring/pull/552)
    * Six new cloud provider pulls cover the load balancers in front of the cluster and the NAT gateways its traffic leaves through. Each is off until resources are listed.
        * `pipeline.metrics.provider.cloudwatch.nlb.loadBalancers`: Network Load Balancers, each as `arn` with its `targetGroups`, for open and new connections, bytes, resets by sender, and healthy and unhealthy targets. An ARN or its CloudWatch form, such as `net/<name>/<id>`, is accepted; Application Load Balancers are refused.
        * `pipeline.metrics.provider.cloudwatch.natGateway.ids`: NAT gateway IDs, for port allocation errors, dropped packets, idle timeouts, and connections.
        * `pipeline.metrics.provider.gcp.loadBalancing.forwardingRules`: passthrough load balancer forwarding rules, external or internal, for packets and bytes in each direction.
        * `pipeline.metrics.provider.gcp.cloudNat.gateways`: Cloud NAT gateway names, for allocation failures, per-VM port use, open connections, and dropped packets by reason.
        * `pipeline.metrics.provider.azure.loadBalancer.clusters`: AKS cluster names, whose `kubernetes` and `kubernetes-internal` load balancers are pulled for data path availability, backend health probes, bytes, and new connections.
        * `pipeline.metrics.provider.azure.natGateway.names`: NAT gateway names, for data path availability, SNAT connections attempted and failed, and dropped packets.
    * The AWS pulls need only `cloudwatch:GetMetricStatistics`, and the GCP pulls only `roles/monitoring.viewer`, which the existing pulls already use. On Azure, the identity needs Monitoring Reader on the AKS cluster's node resource group and on each NAT gateway.
    * Series from the new pulls carry a `provider_pull` label, `up` included. Series from the existing pulls are unchanged.
    * The new families are tiered by each provider's `metricImportance`, like the existing provider families.
    * Infrastructure Networking's Cloud Networking tab draws the new pulls: target and backend health, connections, resets, traffic, and NAT port exhaustion. Each row renders only where its pull runs, with a note on how to turn on the rest. The two placeholder rows are gone.
* Lead the Loki, Alloy and environment overviews with firing alerts
    * [materialize-monitoring#551](https://github.com/MaterializeInc/materialize-monitoring/pull/551)
    * Loki Meta Monitoring, Alloy Meta Monitoring, and the Summary tab of Materialize Environment Overview now count the alerts firing about their subject, and list every alert firing or pending in an **Alerts** row. Each alert's name links to its entry under Common Alerts.
    * An alert count shows the current value. It reads zero only while the Thanos ruler, and every Loki rule group where a Loki ruler runs, are being evaluated and written back. Otherwise it's empty.
    * The `recommended` metric tier adds `loki_prometheus_rule_group_last_evaluation_timestamp_seconds`, `loki_prometheus_rule_group_interval_seconds`, `loki_ruler_wal_prometheus_remote_storage_highest_timestamp_in_seconds`, and `loki_ruler_wal_prometheus_remote_storage_queue_highest_sent_timestamp_seconds`.
* alerts: count memory-limiter exits as replica oom kills
    * [materialize-monitoring#555](https://github.com/MaterializeInc/materialize-monitoring/pull/555)
    * `cluster-replica-oomkilled` now also fires when clusterd's memory limiter kills a user cluster replica (exit code 167), not only on a kernel OOM kill. Expect it to fire more often on clusters with swap enabled.
* Truncate oversized log lines and add a development alert tier
    * [materialize-monitoring#549](https://github.com/MaterializeInc/materialize-monitoring/pull/549)
    * Oversized log lines are cut rather than dropped, and the cut line ends in a suffix that names the rule: `[TRUNCATED:SAFETYCLAMP]`, `[TRUNCATED:LINE]`, or `[TRUNCATED:FIELDS]`.
        * The agent and the gateway clamp every line to `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`). The gateway then cuts lines to `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), with a fixed `250KiB` backstop. Set either variable in `pipeline.env`, with a unit such as `512KiB`; a bare number stops Alloy from loading its configuration.
        * The gateway cuts label values to `2KiB` and structured metadata to a per-entry budget: `512B` for each key it sets, `16KiB` for `msg` and for keys a Loki push client sends, and `16KiB` held back for a push client's own structured metadata. Entries then fit Loki's default limits rather than being refused, as long as a push client's own structured metadata stays under `16KiB`.
        * A clamped JSON or logfmt line no longer parses, so it reaches Loki without its extracted fields.
    * `loki_process_dropped_lines_total` no longer reports the `too large` reason. Cuts count in `loki_process_truncated_fields_total`, labeled by `field`, which the default metric tier keeps.
    * Alloy Meta Monitoring: the **Truncated Lines** panel counts those cuts by `field`, beside the agents' CRI reassembly cuts.
    * Alerts can carry `audience: development`, for conditions the stack has already contained that the people who write the software can remove. An extra route on `audience="development"` sends them to a development channel, and `rules.overrides` accepts the value.
        * `oversized-log-lines` (`severity: notice`, not in the default set) fires when Alloy cut a log line in the past hour. Select it with `rules.selected`.
* Add a postgres_exporter subchart for the metadata and Grafana databases
    * [materialize-monitoring#540](https://github.com/MaterializeInc/materialize-monitoring/pull/540)
    * A `postgres-exporter` subchart (`prometheus-postgres-exporter` 8.2.0, `postgres_exporter` v0.20.1) watches PostgreSQL databases from the inside. It is off by default: enable it with `tags.postgres-exporter: true` and list the databases under `postgres-exporter.targets`. Credentials come from a `postgres-exporter` Secret you create. See the PostgreSQL exporter page for the Secret's shape and the least-privilege `pg_monitor` grant.
    * `externalDependencies.consensus` accepts `flavor: postgres`, with an exporter target's name as `resourceId`. The new `postgres` adapter records `ext:consensus_up`, `ext:consensus_connections_used_ratio`, `ext:consensus_xid_used_ratio`, `ext:consensus_database_bytes` (with a `database` label) and `ext:consensus_version_info` (with a `version` label) for that target.
    * `rules.capabilities` gains a derived capability, `postgres-exporter`, present when the exporter runs.
    * The Materialize Consensus (Metadata) dashboard's Database Internals tab has a PostgreSQL section, rendered where the exporter is scraped, with a Database picker.

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Lock file maintenance (pep621)
        * [materialize-monitoring#592](https://github.com/MaterializeInc/materialize-monitoring/pull/592)
    * Update dependency uv_build to >=0.13,<0.14
        * [materialize-monitoring#527](https://github.com/MaterializeInc/materialize-monitoring/pull/527)
        * [`v0.13.1`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0131)
        * [`v0.13.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0130)
    * Update Rust crate jsonschema to 0.59.0
        * [materialize-monitoring#578](https://github.com/MaterializeInc/materialize-monitoring/pull/578)
        * [`v0.59.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0590---2026-10-16)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#567](https://github.com/MaterializeInc/materialize-monitoring/pull/567)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#568](https://github.com/MaterializeInc/materialize-monitoring/pull/568)
    * Update Rust crate rustls to v0.23.46
        * [materialize-monitoring#560](https://github.com/MaterializeInc/materialize-monitoring/pull/560)
    * Update Rust crate tokio to v1.53.3
        * [materialize-monitoring#557](https://github.com/MaterializeInc/materialize-monitoring/pull/557)
        * [`v1.53.3`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.3): Tokio v1.53.3
    * Update Rust crate serde-saphyr to v2
        * [materialize-monitoring#553](https://github.com/MaterializeInc/materialize-monitoring/pull/553)
        * [`v2.0.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#200-Unreleased)
    * Terraform: run the postgres-exporter and declare metadata databases
        * [materialize-monitoring#542](https://github.com/MaterializeInc/materialize-monitoring/pull/542)
        * The Terraform module runs the postgres-exporter with `enable_postgres_exporter = true`. It watches Grafana's database whenever the module configures one with a password, plus any database in `postgres_exporter_targets`, with passwords from `postgres_exporter_passwords`. The module creates the exporter's `postgres-exporter` Secret and rolls the exporter when a password changes.
        * The Terraform module takes `metadata_databases` (`flavor` and `resource_id`) for the metadata databases a provider pull watches, and a `metadata_database` flag on an exporter target. Both become `externalDependencies.consensus` entries.
        * `node_selector` and `tolerations` reach the postgres-exporter.

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.3.0

* Terraform: run the postgres-exporter and declare metadata databases
    * [materialize-monitoring#542](https://github.com/MaterializeInc/materialize-monitoring/pull/542)
    * The Terraform module runs the postgres-exporter with `enable_postgres_exporter = true`. It watches Grafana's database whenever the module configures one with a password, plus any database in `postgres_exporter_targets`, with passwords from `postgres_exporter_passwords`. The module creates the exporter's `postgres-exporter` Secret and rolls the exporter when a password changes.
    * The Terraform module takes `metadata_databases` (`flavor` and `resource_id`) for the metadata databases a provider pull watches, and a `metadata_database` flag on an exporter target. Both become `externalDependencies.consensus` entries.
    * `node_selector` and `tolerations` reach the postgres-exporter.
* Add a postgres_exporter subchart for the metadata and Grafana databases
    * [materialize-monitoring#540](https://github.com/MaterializeInc/materialize-monitoring/pull/540)
    * A `postgres-exporter` subchart (`prometheus-postgres-exporter` 8.2.0, `postgres_exporter` v0.20.1) watches PostgreSQL databases from the inside. It is off by default: enable it with `tags.postgres-exporter: true` and list the databases under `postgres-exporter.targets`. Credentials come from a `postgres-exporter` Secret you create. See the PostgreSQL exporter page for the Secret's shape and the least-privilege `pg_monitor` grant.
    * `externalDependencies.consensus` accepts `flavor: postgres`, with an exporter target's name as `resourceId`. The new `postgres` adapter records `ext:consensus_up`, `ext:consensus_connections_used_ratio`, `ext:consensus_xid_used_ratio`, `ext:consensus_database_bytes` (with a `database` label) and `ext:consensus_version_info` (with a `version` label) for that target.
    * `rules.capabilities` gains a derived capability, `postgres-exporter`, present when the exporter runs.
    * The Materialize Consensus (Metadata) dashboard's Database Internals tab has a PostgreSQL section, rendered where the exporter is scraped, with a Database picker.
* Move kubectl and the kind node image to Kubernetes 1.36
    * [materialize-monitoring#537](https://github.com/MaterializeInc/materialize-monitoring/pull/537)
    * The kubectl images move to Kubernetes 1.36: `thanos.ruler.autoImportPrometheusRules.sidecar.image.tag` is now `1.36.4`, and `cleanup.grafanaOperator.image.tag` is now `v1.36.5`. Both clear most of the HIGH and CRITICAL CVEs the 1.35 images carried.
        * Kubernetes supports kubectl within one minor of the API server, so 1.34 clusters are now outside the supported range. kubectl doesn't enforce that range, and these images only list, get, and delete custom resources, which work against a 1.34 API server. To stay inside the supported range on 1.34, set both tags to a 1.35 release through values.
* Update the Grafana, node-exporter and Alertmanager charts, and access-log-exporter
    * [materialize-monitoring#539](https://github.com/MaterializeInc/materialize-monitoring/pull/539)
    * The Loki gateway's `access-log-exporter` sidecar is now `0.4.22`. It parses syslog headers more strictly, validates its configuration at startup, and rejects non-finite values. Its image is now distroless `nonroot`, which matches the UID 65532 that this chart already runs it as. Metric names, labels, and values don't change.
    * The node-exporter DaemonSet's pod template no longer carries the `helm.sh/chart` label. Upgrading to this release rolls node-exporter once on every node; later chart upgrades don't restart it unless the workload changes.
    * The Grafana and Alertmanager chart bumps don't change the images that run, because this chart pins its own Grafana, Alertmanager, and config-reloader images.
    * [`v0.4.22`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.22)
    * [`v0.4.21`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.21)
    * [`v0.4.20`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.20)
    * [`v0.4.19`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.19)
    * [`v0.4.18`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.18)
    * [`v0.4.17`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.17)
    * [`v0.4.16`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.16)
    * [`v0.4.15`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.15)
    * [`v0.4.14`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.14)
    * [`v0.4.13`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.13)
    * [`v0.4.12`](https://redirect.github.com/jkroepke/access-log-exporter/releases/tag/v0.4.12)
    * [`v13.6.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-13.6.0)
    * [`v13.5.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/grafana-13.5.1)
    * [`v4.60.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.60.0)
    * [`v4.59.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.59.0)
    * [`v4.58.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.58.0)
    * [`v4.57.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.57.0)
    * [`v4.56.3`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.56.3)
    * [`v4.56.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/prometheus-node-exporter-4.56.2)
    * [`v1.43.3`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-1.43.3)
    * [`v1.43.2`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-1.43.2)
    * [`v1.43.1`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-1.43.1)
    * [`v1.43.0`](https://redirect.github.com/prometheus-community/helm-charts/releases/tag/alertmanager-1.43.0)
* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.20.1
    * [materialize-monitoring#536](https://github.com/MaterializeInc/materialize-monitoring/pull/536)
* Update Loki to 3.7.8 and its Helm chart to 18.15.1
    * [materialize-monitoring#534](https://github.com/MaterializeInc/materialize-monitoring/pull/534)
    * The Loki gateway's latency histograms now report seconds. They used to read 1000× too low, because the chart divided nginx durations that were already in seconds by 1000 ([grafana-community/helm-charts#813](https://redirect.github.com/grafana-community/helm-charts/issues/813)). The affected metrics are `http_request_duration_seconds`, `http_upstream_connect_duration_seconds`, `http_upstream_header_duration_seconds`, and `http_upstream_request_duration_seconds`. If you query or alert on them yourself, multiply any thresholds you tuned against the old values by 1000.
    * Loki `3.7.7` and `3.7.8` are mostly security patches to dependencies, including two HIGH-severity gRPC fixes. `3.7.7` also adds a flag that ignores missing chunks when deleting logs with a line filter.
    * [`v3.7.8`](https://redirect.github.com/grafana/loki/releases/tag/v3.7.8)
    * [`v3.7.7`](https://redirect.github.com/grafana/loki/releases/tag/v3.7.7)
    * [`v18.15.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.15.1)
    * [`v18.15.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.15.0)
    * [`v18.14.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.14.0)
    * [`v18.13.8`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.8)
    * [`v18.13.7`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.7)
    * [`v18.13.6`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.6)
    * [`v18.13.5`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.5)
    * [`v18.13.4`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.4)
    * [`v18.13.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.3)
    * [`v18.13.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.2)
    * [`v18.13.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.1)
    * [`v18.13.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.13.0)
    * [`v18.12.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.12.2)
    * [`v18.12.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.12.1)
    * [`v18.12.0`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.12.0)
    * [`v18.11.7`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.7)
    * [`v18.11.6`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.6)
    * [`v18.11.5`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.5)
    * [`v18.11.4`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.4)
    * [`v18.11.3`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.3)
    * [`v18.11.2`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.2)
    * [`v18.11.1`](https://redirect.github.com/grafana-community/helm-charts/releases/tag/loki-18.11.1)

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.13.0..v0.14.0

## mzmon-lib (shared library) v0.14.0

* Name the Datadog dashboard files datadog-<stem>.json, unblocking the dashboards release
    * [materialize-monitoring#633](https://github.com/MaterializeInc/materialize-monitoring/pull/633)
    * The Datadog dashboard downloads are named `datadog-<stem>.json`, such as `datadog-env-top.json`, so they no longer share a file name with the Grafana render of the same dashboard.
* Datadog dashboards: port every env-top panel, with a parity ledger
    * [materialize-monitoring#630](https://github.com/MaterializeInc/materialize-monitoring/pull/630)
    * Datadog: `env-top`, the Materialize Environment Overview, holds the Grafana dashboard's panels, downloadable as JSON from the Available Dashboards page
        * Environment, namespace, cluster, and replica template variables. Pick one environment and the namespace it runs in: environments reuse cluster and replica ids, and the Kubernetes panels read the namespace.
        * The peek and Iceberg commit latency panels need percentiles enabled for their metrics in Datadog.
        * The Datadog dashboards page lists the panels it draws differently from Grafana or leaves out, such as the alert panels.
* Build dev dependencies without debug info
    * [materialize-monitoring#632](https://github.com/MaterializeInc/materialize-monitoring/pull/632)
* Update Rust crate jsonschema to 0.60.0
    * [materialize-monitoring#627](https://github.com/MaterializeInc/materialize-monitoring/pull/627)
    * [`v0.60.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0601---2026-10-23)
    * [`v0.60.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0600---2026-10-22)
* Update Rust crate zip to v9 [SECURITY]
    * [materialize-monitoring#620](https://github.com/MaterializeInc/materialize-monitoring/pull/620)
    * [`v9.0.5`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#905---2026-10-17)
    * [`v9.0.4`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#904---2026-10-16)
    * [`v9.0.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#903---2026-10-13)
    * [`v9.0.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#902---2026-10-11)
    * [`v9.0.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#901---2026-10-10)
    * [`v9.0.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#900---2026-10-08)
* Add a GCS section to the persist dashboard, and drop its always-zero storage series
    * [materialize-monitoring#625](https://github.com/MaterializeInc/materialize-monitoring/pull/625)
    * The Materialize Persist dashboard's Object Store Internals tab has a GCS section when the GCS Cloud Monitoring pull is on
        * Live data, objects, and average object size per bucket, their daily change, and the live, noncurrent, and soft-deleted split
    * The Materialize Persist dashboard's Storage tab no longer shows orphaned data or uploads in flight, which Materialize always reported as zero
        * `mz_persist_shard_usage_leaked_bytes` and `mz_persist_shard_usage_not_leaked_not_referenced_bytes` leave the extended metric tier
* Datadog dashboards: split widget queries into bare queries and formulas
    * [materialize-monitoring#624](https://github.com/MaterializeInc/materialize-monitoring/pull/624)
* Lock file maintenance (cargo)
    * [materialize-monitoring#603](https://github.com/MaterializeInc/materialize-monitoring/pull/603)
* Datadog dashboards: the build machinery and an env-top preview
    * [materialize-monitoring#587](https://github.com/MaterializeInc/materialize-monitoring/pull/587)
    * Datadog: a preview of the Materialize Environment Overview (`env-top`), with its cluster and replica counts, downloadable as JSON from the Available Dashboards page. Import it through Datadog's API or Terraform's `datadog_dashboard_json`, and pick one environment, because the counts merge environments when several are selected.
* Render canonical label names from labels.yaml in the Materialize monitors (DEP-421)
    * [materialize-monitoring#582](https://github.com/MaterializeInc/materialize-monitoring/pull/582)
    * The Materialize PodMonitors, and the classic and Google Cloud Managed Prometheus scrape configs, add canonical label names beside the labels Materialize emits: `cluster_id`, `replica_id`, `cluster_name`, `cluster_size`, `replica_name`, `replica_size`, `object_name`, `object_type`, `collection_id` and `shard_id`. Each is copied only where it's absent, so it adds no series. [Canonical label names](https://materializeinc.github.io/materialize-monitoring/metrics/scraping/#canonical-labels) lists where each comes from.
    * **Deprecated:** the labels they're copied from. Both names stay on every series for at least 30 days after this release; move queries and alert routes to the canonical names.
        * `instance_id`, `compute_instance`, `compute_cluster_id` and `cluster_environmentd_materialize_cloud_cluster_id` are `cluster_id`
        * `compute_replica_id` and `cluster_environmentd_materialize_cloud_replica_id` are `replica_id`
        * `compute_cluster_name`, and `name` on `mz_cluster_info`, are `cluster_name`; `size` on `mz_cluster_info` is `cluster_size`
        * `name` and `size` on `mz_replica_info` are `replica_name` and `replica_size`
        * `name` and `type` on `mz_object_info` are `object_name` and `object_type`
        * `global_id` is `collection_id`, and `shard` is `shard_id`
    * If you replace `materialize.environmentd.serviceMonitor.metricEndpoints`, `materialize.environmentdSQL.serviceMonitor.metricEndpoints`, `materialize.clusterd.serviceMonitor.metricEndpoints` or `materialize-operator.serviceMonitor.metricEndpoints`, restate the default `metricRelabelings`, or those series lack the canonical labels.
* Split the dashboards chart into one chart per Grafana folder
    * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
    * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
        * The Terraform module installs all three, with no variable changes.
        * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
        * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
        * Dashboard UIDs, titles, and links don't change.
* Lock file maintenance (pep621)
    * [materialize-monitoring#592](https://github.com/MaterializeInc/materialize-monitoring/pull/592)
* Update dependency uv_build to >=0.13,<0.14
    * [materialize-monitoring#527](https://github.com/MaterializeInc/materialize-monitoring/pull/527)
    * [`v0.13.1`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0131)
    * [`v0.13.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0130)
* Update Rust crate jsonschema to 0.59.0
    * [materialize-monitoring#578](https://github.com/MaterializeInc/materialize-monitoring/pull/578)
    * [`v0.59.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0590---2026-10-16)
* Lock file maintenance (cargo)
    * [materialize-monitoring#567](https://github.com/MaterializeInc/materialize-monitoring/pull/567)
* Lock file maintenance (pep621)
    * [materialize-monitoring#568](https://github.com/MaterializeInc/materialize-monitoring/pull/568)
* Pull load balancer and NAT gateway metrics, and fill infra-net's Cloud Networking tab
    * [materialize-monitoring#552](https://github.com/MaterializeInc/materialize-monitoring/pull/552)
    * Six new cloud provider pulls cover the load balancers in front of the cluster and the NAT gateways its traffic leaves through. Each is off until resources are listed.
        * `pipeline.metrics.provider.cloudwatch.nlb.loadBalancers`: Network Load Balancers, each as `arn` with its `targetGroups`, for open and new connections, bytes, resets by sender, and healthy and unhealthy targets. An ARN or its CloudWatch form, such as `net/<name>/<id>`, is accepted; Application Load Balancers are refused.
        * `pipeline.metrics.provider.cloudwatch.natGateway.ids`: NAT gateway IDs, for port allocation errors, dropped packets, idle timeouts, and connections.
        * `pipeline.metrics.provider.gcp.loadBalancing.forwardingRules`: passthrough load balancer forwarding rules, external or internal, for packets and bytes in each direction.
        * `pipeline.metrics.provider.gcp.cloudNat.gateways`: Cloud NAT gateway names, for allocation failures, per-VM port use, open connections, and dropped packets by reason.
        * `pipeline.metrics.provider.azure.loadBalancer.clusters`: AKS cluster names, whose `kubernetes` and `kubernetes-internal` load balancers are pulled for data path availability, backend health probes, bytes, and new connections.
        * `pipeline.metrics.provider.azure.natGateway.names`: NAT gateway names, for data path availability, SNAT connections attempted and failed, and dropped packets.
    * The AWS pulls need only `cloudwatch:GetMetricStatistics`, and the GCP pulls only `roles/monitoring.viewer`, which the existing pulls already use. On Azure, the identity needs Monitoring Reader on the AKS cluster's node resource group and on each NAT gateway.
    * Series from the new pulls carry a `provider_pull` label, `up` included. Series from the existing pulls are unchanged.
    * The new families are tiered by each provider's `metricImportance`, like the existing provider families.
    * Infrastructure Networking's Cloud Networking tab draws the new pulls: target and backend health, connections, resets, traffic, and NAT port exhaustion. Each row renders only where its pull runs, with a note on how to turn on the rest. The two placeholder rows are gone.
* Update Rust crate rustls to v0.23.46
    * [materialize-monitoring#560](https://github.com/MaterializeInc/materialize-monitoring/pull/560)
* Update Rust crate tokio to v1.53.3
    * [materialize-monitoring#557](https://github.com/MaterializeInc/materialize-monitoring/pull/557)
    * [`v1.53.3`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.3): Tokio v1.53.3
* Lead the Loki, Alloy and environment overviews with firing alerts
    * [materialize-monitoring#551](https://github.com/MaterializeInc/materialize-monitoring/pull/551)
    * Loki Meta Monitoring, Alloy Meta Monitoring, and the Summary tab of Materialize Environment Overview now count the alerts firing about their subject, and list every alert firing or pending in an **Alerts** row. Each alert's name links to its entry under Common Alerts.
    * An alert count shows the current value. It reads zero only while the Thanos ruler, and every Loki rule group where a Loki ruler runs, are being evaluated and written back. Otherwise it's empty.
    * The `recommended` metric tier adds `loki_prometheus_rule_group_last_evaluation_timestamp_seconds`, `loki_prometheus_rule_group_interval_seconds`, `loki_ruler_wal_prometheus_remote_storage_highest_timestamp_in_seconds`, and `loki_ruler_wal_prometheus_remote_storage_queue_highest_sent_timestamp_seconds`.
* Update Rust crate serde-saphyr to v2
    * [materialize-monitoring#553](https://github.com/MaterializeInc/materialize-monitoring/pull/553)
    * [`v2.0.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#200-Unreleased)
* Truncate oversized log lines and add a development alert tier
    * [materialize-monitoring#549](https://github.com/MaterializeInc/materialize-monitoring/pull/549)
    * Oversized log lines are cut rather than dropped, and the cut line ends in a suffix that names the rule: `[TRUNCATED:SAFETYCLAMP]`, `[TRUNCATED:LINE]`, or `[TRUNCATED:FIELDS]`.
        * The agent and the gateway clamp every line to `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`). The gateway then cuts lines to `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), with a fixed `250KiB` backstop. Set either variable in `pipeline.env`, with a unit such as `512KiB`; a bare number stops Alloy from loading its configuration.
        * The gateway cuts label values to `2KiB` and structured metadata to a per-entry budget: `512B` for each key it sets, `16KiB` for `msg` and for keys a Loki push client sends, and `16KiB` held back for a push client's own structured metadata. Entries then fit Loki's default limits rather than being refused, as long as a push client's own structured metadata stays under `16KiB`.
        * A clamped JSON or logfmt line no longer parses, so it reaches Loki without its extracted fields.
    * `loki_process_dropped_lines_total` no longer reports the `too large` reason. Cuts count in `loki_process_truncated_fields_total`, labeled by `field`, which the default metric tier keeps.
    * Alloy Meta Monitoring: the **Truncated Lines** panel counts those cuts by `field`, beside the agents' CRI reassembly cuts.
    * Alerts can carry `audience: development`, for conditions the stack has already contained that the people who write the software can remove. An extra route on `audience="development"` sends them to a development channel, and `rules.overrides` accepts the value.
        * `oversized-log-lines` (`severity: notice`, not in the default set) fires when Alloy cut a log line in the past hour. Select it with `rules.selected`.
* Terraform: run the postgres-exporter and declare metadata databases
    * [materialize-monitoring#542](https://github.com/MaterializeInc/materialize-monitoring/pull/542)
    * The Terraform module runs the postgres-exporter with `enable_postgres_exporter = true`. It watches Grafana's database whenever the module configures one with a password, plus any database in `postgres_exporter_targets`, with passwords from `postgres_exporter_passwords`. The module creates the exporter's `postgres-exporter` Secret and rolls the exporter when a password changes.
    * The Terraform module takes `metadata_databases` (`flavor` and `resource_id`) for the metadata databases a provider pull watches, and a `metadata_database` flag on an exporter target. Both become `externalDependencies.consensus` entries.
    * `node_selector` and `tolerations` reach the postgres-exporter.
* Add a postgres_exporter subchart for the metadata and Grafana databases
    * [materialize-monitoring#540](https://github.com/MaterializeInc/materialize-monitoring/pull/540)
    * A `postgres-exporter` subchart (`prometheus-postgres-exporter` 8.2.0, `postgres_exporter` v0.20.1) watches PostgreSQL databases from the inside. It is off by default: enable it with `tags.postgres-exporter: true` and list the databases under `postgres-exporter.targets`. Credentials come from a `postgres-exporter` Secret you create. See the PostgreSQL exporter page for the Secret's shape and the least-privilege `pg_monitor` grant.
    * `externalDependencies.consensus` accepts `flavor: postgres`, with an exporter target's name as `resourceId`. The new `postgres` adapter records `ext:consensus_up`, `ext:consensus_connections_used_ratio`, `ext:consensus_xid_used_ratio`, `ext:consensus_database_bytes` (with a `database` label) and `ext:consensus_version_info` (with a `version` label) for that target.
    * `rules.capabilities` gains a derived capability, `postgres-exporter`, present when the exporter runs.
    * The Materialize Consensus (Metadata) dashboard's Database Internals tab has a PostgreSQL section, rendered where the exporter is scraped, with a Database picker.
* Add a Thanos meta-monitoring dashboard, with firing alerts on its Overview
    * [materialize-monitoring#525](https://github.com/MaterializeInc/materialize-monitoring/pull/525)

## materialize-monitoring (Helm chart + Terraform module) v1.2.0

* Update alloy Helm Chart to v1.13.1
    * [materialize-monitoring#517](https://github.com/MaterializeInc/materialize-monitoring/pull/517)
    * [`v1.13.1`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.13.1)
* Port the Terraform render check to Rust
    * [materialize-monitoring#506](https://github.com/MaterializeInc/materialize-monitoring/pull/506)
* Update thanos Helm Chart to v0.47.2
    * [materialize-monitoring#508](https://github.com/MaterializeInc/materialize-monitoring/pull/508)
    * [`v0.47.2`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.47.2)
    * [`v0.47.1`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.47.1)
    * [`v0.47.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.47.0)
* Update docker.io/kiwigrid/k8s-sidecar Docker tag to v2.14.1
    * [materialize-monitoring#519](https://github.com/MaterializeInc/materialize-monitoring/pull/519)
    * [`v2.14.1`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.14.1)
    * [`v2.14.0`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.14.0)
    * [`v2.13.4`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.13.4)
* Update docker.io/kiwigrid/k8s-sidecar Docker tag to v2.13.3
    * [materialize-monitoring#515](https://github.com/MaterializeInc/materialize-monitoring/pull/515)
    * [`v2.13.3`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.13.3)
    * [`v2.13.2`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.13.2)
    * [`v2.13.1`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.13.1)
    * [`v2.13.0`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.13.0)
    * [`v2.12.0`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.12.0)
* Update grafana Helm Chart to v13.5.0
    * [materialize-monitoring#511](https://github.com/MaterializeInc/materialize-monitoring/pull/511)
* Update grafana Helm Chart to v13.4.0
    * [materialize-monitoring#501](https://github.com/MaterializeInc/materialize-monitoring/pull/501)
* Update grafana Helm Chart to v13
    * [materialize-monitoring#468](https://github.com/MaterializeInc/materialize-monitoring/pull/468)
    * The Grafana subchart now mounts its own `emptyDir` at `/tmp`, and the chart no longer sets `grafana.extraEmptyDirMounts`. A values file that sets `grafana.extraEmptyDirMounts` must drop its `/tmp` entry; the render fails until it does. `grafana.containerSecurityContext` and `grafana.image` are unchanged: Grafana still runs the pinned full image, not the subchart's new `-distroless` default.
    * [`v13.2.3`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1323-2026-09-29)
    * [`v13.2.2`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1322-2026-09-15)
    * [`v13.2.1`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1321-2026-09-02)
    * [`v13.2.0`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1320-2026-08-18)
    * [`v13.1.0`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1310-2026-06-23)
* Rename docs reference/internal to reference/development
    * [materialize-monitoring#498](https://github.com/MaterializeInc/materialize-monitoring/pull/498)

### Dependencies

* <details><summary>Included Pipelines @ v0.12.0..v0.13.0</summary>

    * Add a Thanos meta-monitoring dashboard, with firing alerts on its Overview
        * [materialize-monitoring#525](https://github.com/MaterializeInc/materialize-monitoring/pull/525)
    * Replace serde_yaml_ng with serde-saphyr
        * [materialize-monitoring#529](https://github.com/MaterializeInc/materialize-monitoring/pull/529)
        * Pre-rendered dashboards and the rules `_index.yaml` now use double quotes where a string needs quoting. The parsed content is unchanged, but a byte-level diff of vendored files will show the requoting.
    * Add CNPG and Rook Ceph tabs to the Consensus and Persist dashboards
        * [materialize-monitoring#509](https://github.com/MaterializeInc/materialize-monitoring/pull/509)
        * Materialize Consensus has a new Database Internals tab for metadata databases on CloudNativePG, and Materialize Persist a new Object Store Internals tab for persist buckets on Ceph run by Rook. Each appears only when the dependency is scraped — a `PodMonitor` for the CNPG cluster, or Rook's manager and `rook-ceph-exporter` `ServiceMonitor`s — and has a picker, shown only inside that tab's section, for which cluster serves the environment.

  </details>

* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Release mzmon-lib (shared library) v0.13.0
        * [materialize-monitoring#484](https://github.com/MaterializeInc/materialize-monitoring/pull/484)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#520](https://github.com/MaterializeInc/materialize-monitoring/pull/520)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#521](https://github.com/MaterializeInc/materialize-monitoring/pull/521)
    * Update Rust crate hyper to v1.12.0
        * [materialize-monitoring#507](https://github.com/MaterializeInc/materialize-monitoring/pull/507)
        * [`v1.12.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1120-2026-10-06)
    * Update Rust crate jsonschema to v0.58.6
        * [materialize-monitoring#505](https://github.com/MaterializeInc/materialize-monitoring/pull/505)
        * [`v0.58.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0586---2026-10-06)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v1.1.0

* Size the gateway for the series it holds, and keep its memory limiter behind the GC
    * [materialize-monitoring#496](https://github.com/MaterializeInc/materialize-monitoring/pull/496)
    * The alloy-gateway's default memory is now 2Gi, request and limit, up from 768Mi. The old size was set when the gateway carried logs only. A gateway holds about 200MiB plus 2.6KiB per series it scrapes, and below this it ran its garbage collector constantly. Installs that set `alloy-gateway.alloy.resources` keep their own values; check them against the sizing note in `values.yaml`.
    * The gateway's `GOMEMLIMIT` is now 80% of its memory limit, set with `AUTOMEMLIMIT: "0.8"` in `alloy-gateway.alloy.extraEnv`, instead of a fixed `600MiB`. An explicit `GOMEMLIMIT` there still takes precedence and does not follow the limit. A list that sets neither falls back to Alloy's own 90%.
    * The gateway's memory limiter now refuses data only above 85% of its memory limit, instead of about 60%. The garbage collector now acts before scrapes are refused.
    * The gateway's autoscaler now scales down only after an hour of low CPU, one pod per ten minutes.
* Alert on a gateway refusing its scrapes, and stop reading the gaps as a stall
    * [materialize-monitoring#493](https://github.com/MaterializeInc/materialize-monitoring/pull/493)
    * New default alert `alloy-gateway-refusing-scrapes` (warning). It fires when an alloy-gateway pod's memory limiter has been discarding its scrapes for 15 minutes. While it fires, every target that pod scrapes is missing from the metrics store. It is a LogQL rule, so it needs the bundled Loki ruler.
    * `clusterd-not-receiving-commands` no longer fires on a healthy replica whose scrapes are missing. It now needs at least two scraped samples in its window.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0

## materialize-monitoring (Helm chart + Terraform module) v1.0.0

The first stable release of the Helm chart and the Terraform module, which share this version.
From here, a breaking change to the committed surface owes a deprecation cycle under the [stability guarantees](https://materializeinc.github.io/materialize-monitoring/reference/stability/).
Before 1.0, a breaking change could ride a minor release.

On top of v0.33.0, this release carries only the dependency updates below.
An install on an older 0.x release should read [Upgrading](https://materializeinc.github.io/materialize-monitoring/operating/upgrading/) first, which covers the StatefulSet fields an upgrade cannot patch.

### What 1.0 ships

| Area | At 1.0 |
|---|---|
| Delivery | The umbrella chart, published to GHCR as an OCI artifact, and the Terraform module that installs it. The per-cloud wrappers in `materialize-terraform-self-managed` turn observability on by default. Profiles cover sizing, scheduling, storage class, private registries, Grafana ingress and persistence, and mTLS. The optional CRDs chart and the dashboards chart keep version streams of their own |
| Collection | An Alloy agent for pod logs and the node journal, and an Alloy gateway for metrics. The gateway scrapes Materialize, kube-state-metrics, node-exporter, every kubelet's cAdvisor, the AWS VPC CNI, Cilium and kube-proxy. It also pulls [provider metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/) from CloudWatch, Cloud Monitoring and Azure Monitor. A multi-line Rust panic arrives as one log entry |
| Destinations | The bundled Loki and Thanos, any number of Prometheus remote-write destinations, OTLP, Datadog and Google Cloud's Telemetry API, each filtered by importance tier |
| Dashboards | Through the dashboards chart: `env-top`, `env-logs`, `env-upgrade`, `env-persist` and `env-consensus` for Materialize, and `infra-logs`, `infra-nodes`, `infra-net`, `infra-autoscaling`, `infra-karpenter`, `infra-cloud`, `infra-loki` and `infra-alloy` for the platform underneath. See [All Dashboards](https://materializeinc.github.io/materialize-monitoring/dashboards/all/) |
| Alerting | Thanos and Loki rulers notifying a highly available Alertmanager, with severity-to-receiver presets, capability-tagged rules, notification templates that link to Grafana, and a Terraform surface. Thirty-four alerts are in the default set, three of them log-derived, beside the `ext:consensus_*` recording rules. Alert and recording-rule names are part of the committed surface. See [Alert Architecture](https://materializeinc.github.io/materialize-monitoring/alerting/architecture/) |
| Security | A NetworkPolicy on every component, opt-in mTLS through cert-manager in three phases, and Trivy scanning of the rendered chart and the published images |
| Qualification | Render checks against every Terraform example, two kind end-to-end tiers, and an end-to-end suite run against real cloud installs |
| Release | A SemVer stream per artifact, a changelog carrying the notes each pull request wrote for consumers, and a committed-surface check at release time |

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* <details><summary>Included mzmon-lib (shared library) @ v0.12.0..v0.13.0</summary>

    * Update Rust crate tokio to v1.53.2
        * [materialize-monitoring#490](https://github.com/MaterializeInc/materialize-monitoring/pull/490)
        * [`v1.53.2`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.2): Tokio v1.53.2
    * Write the chart README badge in release PRs, and collapse dependency rollups
        * [materialize-monitoring#489](https://github.com/MaterializeInc/materialize-monitoring/pull/489)
        * Dependency rollups in `CHANGELOG.md` (`Included <component> @ vPREV..vNEW`) collapse the PRs nested under them in a `<details>`.

  </details>

## materialize-monitoring (Helm chart + Terraform module) v0.33.0

* Ship default notification templates that link to Grafana
    * [materialize-monitoring#488](https://github.com/MaterializeInc/materialize-monitoring/pull/488)
    * The chart ships default notification templates and makes them Alertmanager's built-in defaults (`alerting.defaultTemplates`, on by default). Receivers that set no `title`, `text` or link of their own now get:
        * A subject naming the alert, `cluster/namespace` and severity. This changes Slack titles, email subjects and PagerDuty/Opsgenie incident titles.
        * A Slack body with the summary, description, one line per alert, and links to the runbook, the alert group in Grafana and a pre-filled Grafana silence. Slack colour follows severity.
        * Links into Grafana instead of Alertmanager's pod address. Set `alerting.defaultTemplates: false` to keep Alertmanager's built-ins.
    * New `alerting.grafanaURL`: the address people open Grafana at, for those links. Empty derives it from `grafana.ini.server.root_url`, or from `connections.grafana.external.url` for an external Grafana. With no address, notifications carry no Grafana links, and the render warns once a receiver exists.
    * `alerting.templates` files now load after the chart's `mzmon.gotmpl`, so redefining a name there (including Alertmanager's built-ins such as `slack.default.text`) overrides the chart's. The `mzmon.` template prefix is reserved for the chart.
    * Terraform: `alerting.default_templates` and `alerting.grafana_url`.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.12.0..v0.13.0
    * Update Rust crate jsonschema to v0.58.5
        * [materialize-monitoring#486](https://github.com/MaterializeInc/materialize-monitoring/pull/486)
        * [`v0.58.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0585---2026-10-02)

## mzmon-lib (shared library) v0.13.0

* Replace serde_yaml_ng with serde-saphyr
    * [materialize-monitoring#529](https://github.com/MaterializeInc/materialize-monitoring/pull/529)
    * Pre-rendered dashboards and the rules `_index.yaml` now use double quotes where a string needs quoting. The parsed content is unchanged, but a byte-level diff of vendored files will show the requoting.
* Port the Terraform render check to Rust
    * [materialize-monitoring#506](https://github.com/MaterializeInc/materialize-monitoring/pull/506)
* Add CNPG and Rook Ceph tabs to the Consensus and Persist dashboards
    * [materialize-monitoring#509](https://github.com/MaterializeInc/materialize-monitoring/pull/509)
    * Materialize Consensus has a new Database Internals tab for metadata databases on CloudNativePG, and Materialize Persist a new Object Store Internals tab for persist buckets on Ceph run by Rook. Each appears only when the dependency is scraped — a `PodMonitor` for the CNPG cluster, or Rook's manager and `rook-ceph-exporter` `ServiceMonitor`s — and has a picker, shown only inside that tab's section, for which cluster serves the environment.
* Lock file maintenance (cargo)
    * [materialize-monitoring#520](https://github.com/MaterializeInc/materialize-monitoring/pull/520)
* Lock file maintenance (pep621)
    * [materialize-monitoring#521](https://github.com/MaterializeInc/materialize-monitoring/pull/521)
* Update Rust crate hyper to v1.12.0
    * [materialize-monitoring#507](https://github.com/MaterializeInc/materialize-monitoring/pull/507)
    * [`v1.12.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1120-2026-10-06)
* Update Rust crate jsonschema to v0.58.6
    * [materialize-monitoring#505](https://github.com/MaterializeInc/materialize-monitoring/pull/505)
    * [`v0.58.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0586---2026-10-06)
* Rename docs reference/internal to reference/development
    * [materialize-monitoring#498](https://github.com/MaterializeInc/materialize-monitoring/pull/498)
* Update Rust crate tokio to v1.53.2
    * [materialize-monitoring#490](https://github.com/MaterializeInc/materialize-monitoring/pull/490)
    * [`v1.53.2`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.2): Tokio v1.53.2
* Write the chart README badge in release PRs, and collapse dependency rollups
    * [materialize-monitoring#489](https://github.com/MaterializeInc/materialize-monitoring/pull/489)
    * Dependency rollups in `CHANGELOG.md` (`Included <component> @ vPREV..vNEW`) collapse the PRs nested under them in a `<details>`.
* Update Rust crate jsonschema to v0.58.5
    * [materialize-monitoring#486](https://github.com/MaterializeInc/materialize-monitoring/pull/486)
    * [`v0.58.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0585---2026-10-02)
* Let alerts read recorded series, and split persist-failures by dependency
    * [materialize-monitoring#483](https://github.com/MaterializeInc/materialize-monitoring/pull/483)
    * Alerts can read the normalized `ext:*` recorded series. Such an alert installs wherever any recording rule producing what it reads installs, and Common Alerts lists what each one reads.
    * **`persist-failures` is split.** Three new alerts join the default set:
        * `consensus-unreachable` (critical) fires when no call to the metadata database has succeeded for five minutes, or a cloud provider reports it down.
        * `consensus-failures` (warning) fires on ten minutes of indeterminate metadata-database failures.
        * `blob-failures` (warning) fires on ten minutes of failed object-storage calls, by operation.
    * `persist-failures` now covers only persist's own failures: compaction, read leases, state updates, columnar validation and statistics. It no longer fires on a failing metadata database or object store, or on `mz_persist_cmd_failed_count`. It remains outside the default set.
    * A metric destination filtering by `minMetricImportance` now receives `ext:consensus_up`, and no longer receives `mz_persist_blob_failures` or `mz_persist_cmd_failed_count`, which no bundled rule reads any more.

## materialize-monitoring (Helm chart + Terraform module) v0.32.0

* Merge Receive's restart overlaps in the Thanos Compactor, and add a metrics architecture page
    * [materialize-monitoring#482](https://github.com/MaterializeInc/materialize-monitoring/pull/482)
    * The Thanos Compactor now runs with vertical compaction and deduplicates Receive replicas.
        * **Changed:** `thanos.compactor.extraArgs` has a chart default: `--log.level=info`, `--log.format=logfmt`, `--consistency-delay=30m`, `--compact.enable-vertical-compaction` and `--deduplication.replica-label=receive_replica`. An override replaces the whole list and has to restate both flags. The other three match Thanos's own defaults.
        * A Compactor halted with `overlaps found while gathering blocks` recovers on its next start with no manual repair. Expect the first run to work through the backlog before downsampling catches up.
        * Compacted blocks lose the `receive_replica` external label, and the bucket keeps one copy of each series instead of one per Receive replica. This is irreversible for the blocks it touches. Queries are unchanged, because Thanos Query already deduplicates on `receive_replica`.
        * Downsampled blocks written before the upgrade are marked `no-compact` and keep their per-replica copies until retention expires them.
        * Upgrading with `helm upgrade --reuse-values` keeps the previous chart's defaults and does not apply this change. Use `--reset-then-reuse-values`.
    * New docs page: Metrics > Architecture.
* Let alerts read recorded series, and split persist-failures by dependency
    * [materialize-monitoring#483](https://github.com/MaterializeInc/materialize-monitoring/pull/483)
    * Alerts can read the normalized `ext:*` recorded series. Such an alert installs wherever any recording rule producing what it reads installs, and Common Alerts lists what each one reads.
    * **`persist-failures` is split.** Three new alerts join the default set:
        * `consensus-unreachable` (critical) fires when no call to the metadata database has succeeded for five minutes, or a cloud provider reports it down.
        * `consensus-failures` (warning) fires on ten minutes of indeterminate metadata-database failures.
        * `blob-failures` (warning) fires on ten minutes of failed object-storage calls, by operation.
    * `persist-failures` now covers only persist's own failures: compaction, read leases, state updates, columnar validation and statistics. It no longer fires on a failing metadata database or object store, or on `mz_persist_cmd_failed_count`. It remains outside the default set.
    * A metric destination filtering by `minMetricImportance` now receives `ext:consensus_up`, and no longer receives `mz_persist_blob_failures` or `mz_persist_cmd_failed_count`, which no bundled rule reads any more.
* Record the normalized ext:consensus_* series, with a producer for the registry's rules: branch
    * [materialize-monitoring#475](https://github.com/MaterializeInc/materialize-monitoring/pull/475)
    * New recording rules record the metadata (consensus) database as normalized `ext:consensus_*` series, listed on the new Recorded Series reference page. They install wherever `rules.enabled` is true and their source is present; no selection is needed.
        * `ext:consensus_up` and `ext:consensus_commit_latency_seconds:p99` come from Materialize's own calls, carry `flavor="persist"` and `namespace`, and need no configuration.
        * `ext:consensus_up`, `ext:consensus_storage_used_ratio` and `ext:consensus_xid_used_ratio` from the CloudWatch, Cloud Monitoring and Azure Monitor pulls carry `flavor` (`rds`, `cloudsql`, `azure-postgres`) and `resource`, where the provider publishes each.
    * New value `externalDependencies.consensus`, a list of `{flavor, resourceId}` naming which databases a provider pull watches are a metadata database. The provider-sourced `ext:consensus_*` series record only these, so a pull that also watches Grafana's database no longer needs to be told apart by hand. The render warns when a pull watches databases and none is named.
    * `rules.capabilities` gains three derived capabilities, `cloudwatch`, `cloud-monitoring` and `azure-monitor`, present when the matching `pipeline.metrics.provider.*` pull is enabled.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.12.0..v0.13.0
    * Release mzmon-lib (shared library) v0.12.0
        * [materialize-monitoring#295](https://github.com/MaterializeInc/materialize-monitoring/pull/295)

## materialize-monitoring (Helm chart + Terraform module) v0.31.0

* Expose Materialize pod labels on kube_pod_labels
    * [materialize-monitoring#479](https://github.com/MaterializeInc/materialize-monitoring/pull/479)
    * `kube_pod_labels` now names the Materialize cluster and replica a pod runs, as `cluster_id`, `replica_id` and `replica_size`, and `environment_id` once the Materialize operator sets the `materialize.cloud/environment-id` pod label.
        * Published by a new `pods` entry in `kube-state-metrics.metricLabelsAllowlist` and renamed from the `label_*` form by `kube-state-metrics.prometheus.monitor.http.metricRelabelings`. Helm replaces lists, so an override of either restates the chart's entries.
        * Join a `kube_pod_*` family onto it on `namespace` and `pod`, and wrap `kube_pod_labels` in `group by` first, or the join fails under more than one kube-state-metrics replica.
    * New Terraform input `kube_state_metrics_pod_labels` adds pod labels, such as an ownership label for cost-center allocation, to that allowlist entry without restating it. Each arrives as `label_<key>`.
* Google Cloud metrics: export over OTLP to the Telemetry API, typed
    * [materialize-monitoring#474](https://github.com/MaterializeInc/materialize-monitoring/pull/474)
    * **Changed:** the Google Cloud metrics destination writes somewhere else. `googleCloudExporter` (Terraform `google_cloud_metrics`) now sends OTLP to Google's Telemetry API instead of using `otelcol.exporter.googlecloud`, and metrics land as `prometheus.googleapis.com/<name>/<kind>` instead of `workload.googleapis.com/mzmon/<name>`. **Cloud Monitoring dashboards, alerting policies and anything else reading the old metric types stop receiving data and have to be repointed.** The old types are not deleted.
        * **Enable the `telemetry.googleapis.com` API on the project before upgrading with this destination on.** Without it every export is refused, and nothing else fails. `roles/monitoring.metricWriter` is still the only role needed.
        * Metrics are billed per sample ingested instead of per byte, about $75 a month at `recommended` on a test install where the old export cost about $2,400.
        * Series carry the `prometheus_target` labels (`project_id`, `location`, `cluster`, `namespace`, `job`, `instance`) and `collected_by="materialize-monitoring"`.
        * Counter values start from zero at the gateway's first scrape, so they differ from Thanos; `rate()` and `increase()` agree.
        * New values `googleCloudExporter.project` and `googleCloudExporter.location` are needed only off GKE.
    * **Changed:** there is no metric prefix any more. `googleCloudExporter.prefix` is removed from the chart values, along with `instrumentation_library_labels`, `skip_create_descriptor` and `service_resource_labels`; setting any of them renders a warning and does nothing.
    * **Deprecated:** Terraform `google_cloud_metrics.prefix` is ignored and warns at plan time; remove it. There is no replacement, because the Telemetry API has no prefix to choose. Everything else in `google_cloud_metrics` is unchanged.
    * **Changed:** the gateway's scrapes honor metric metadata, so every OTLP destination (Google Cloud, Datadog, generic OTLP) receives typed metrics: counters as cumulative sums, histograms as histograms. Metric names in Datadog change accordingly. Thanos and other remote-write destinations are unchanged.
    * `alloy-gateway.alloy.stabilityLevel` now defaults to `experimental`, which the scrapes require; the chart refuses any other level.
    * The agent and gateway now run the Alloy v1.20.0 image their `image.tag` names. Since the bump to `v1.20.0-mz3`, a stale `image.digest` had kept both on Alloy v1.19.2.
    * `denyMetrics` entries match per Prometheus series against typed histograms: denying `foo_bucket` still keeps `foo_count` and `foo_sum`.
* Update grafana-operator to v5.25.0
    * [materialize-monitoring#460](https://github.com/MaterializeInc/materialize-monitoring/pull/460)
* Update docker.io/kiwigrid/k8s-sidecar Docker tag to v2.11.2
    * [materialize-monitoring#458](https://github.com/MaterializeInc/materialize-monitoring/pull/458)
    * [`v2.11.2`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.11.2)
    * [`v2.11.1`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.11.1)
    * [`v2.11.0`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.11.0)
    * [`v2.10.3`](https://redirect.github.com/kiwigrid/k8s-sidecar/releases/tag/2.10.3)
* Update kube-state-metrics Helm Chart to v8.6.0
    * [materialize-monitoring#461](https://github.com/MaterializeInc/materialize-monitoring/pull/461)
* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.20.0
    * [materialize-monitoring#459](https://github.com/MaterializeInc/materialize-monitoring/pull/459)
* Update quay.io/prometheus-operator/prometheus-config-reloader Docker tag to v0.94.1
    * [materialize-monitoring#464](https://github.com/MaterializeInc/materialize-monitoring/pull/464)
* Update quay.io/prometheus/alertmanager Docker tag to v0.34.1
    * [materialize-monitoring#453](https://github.com/MaterializeInc/materialize-monitoring/pull/453)
    * [`v0.34.1`](https://redirect.github.com/prometheus/alertmanager/releases/tag/v0.34.1): 0.34.1 / 2026-09-17

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate hyper-util to v0.1.21
        * [materialize-monitoring#404](https://github.com/MaterializeInc/materialize-monitoring/pull/404)
        * [`v0.1.21`](https://redirect.github.com/hyperium/hyper-util/blob/HEAD/CHANGELOG.md#0121-2026-09-24)

## materialize-monitoring (Helm chart + Terraform module) v0.30.0

* Shard the Loki ruler's rule groups across its two replicas
    * [materialize-monitoring#444](https://github.com/MaterializeInc/materialize-monitoring/pull/444)
    * The Loki ruler's two replicas now divide the rule groups between them (`loki.loki.rulerConfig.enable_sharding: true`), so each rule is evaluated once rather than once per replica. Before this, every Loki alert reached Alertmanager twice.
        * A ruler that stops cleanly hands its groups over within one evaluation. One lost with its node hands them over after two minutes, and they are not evaluated until then.
        * Recording-rule samples from the Loki ruler carry `instance="loki-ruler"` rather than the pod name, and `POD_NAME` is removed from `loki.ruler.extraEnv`. An override of `write_relabel_configs` that still names `${POD_NAME}` should restate the env var or switch to the constant.
        * The upgrade rolls every Loki component, since they share one configuration.
* Update grafana Docker tag to v12.11.2
    * [materialize-monitoring#450](https://github.com/MaterializeInc/materialize-monitoring/pull/450)
* Thanos: datasource scrape interval, distinct SQL endpoint series, ruler on subchart remoteWrite
    * [materialize-monitoring#447](https://github.com/MaterializeInc/materialize-monitoring/pull/447)
    * The Thanos Grafana datasource now sets `jsonData.timeInterval` to the slower of `pipeline.metrics.kubelet.scrapeInterval` and `pipeline.metrics.kubeProxy.scrapeInterval` (60s by default), so `rate()` panels over cAdvisor and kube-proxy metrics draw continuously instead of as scattered points. Panels over faster-scraped metrics get a 60s minimum step. `connections.datasources.thanos.jsonData.timeInterval` overrides it, and the render warns when an override is shorter than the chart's value.
    * Series from the environmentd SQL `PodMonitor` (`/metrics/mz_compute`, `mz_frontier`, `mz_storage`, `mz_usage`) carry a new `metrics_path` label, so that job's `up` and `scrape_*` have one series per path rather than one shared series.
    * The Thanos ruler's stateless mode is now the subchart's `thanos.ruler.remoteWrite`, and the ruler no longer passes `--objstore.config-file` or runs a block shipper.
        * The remote-write configuration is a Secret, `thanos-ruler-remote-write-v2` or `-v2-tls`, named by `thanos.ruler.remoteWrite.secretName`; it was a ConfigMap mounted through `thanos.ruler.extraVolumes`. `profiles/mtls.values.yaml` now sets `secretName`.
        * `thanos.ruler.extraArgs` no longer carries `--remote-write.config-file`, and `extraVolumes` / `extraVolumeMounts` no longer carry a `remote-write` entry. A values override that still restates either now fails the render with what to remove. Terraform installs are unaffected; Helm installs upgrading with `--reuse-values` or a copied mTLS override need the entries dropped.
        * To write rule results elsewhere, name another Secret in `secretName`, or set `secretName: ""` with `createSecret: true` and the configuration in `config`.
* Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
    * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
    * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
    * docs: flatten reference/stable-metrics into reference, and reorder by use
        * [materialize-monitoring#442](https://github.com/MaterializeInc/materialize-monitoring/pull/442)
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0

## Dashboards (Helm chart) v0.19.0

* Add a Thanos meta-monitoring dashboard, with firing alerts on its Overview
    * [materialize-monitoring#525](https://github.com/MaterializeInc/materialize-monitoring/pull/525)
* Replace serde_yaml_ng with serde-saphyr
    * [materialize-monitoring#529](https://github.com/MaterializeInc/materialize-monitoring/pull/529)
    * Pre-rendered dashboards and the rules `_index.yaml` now use double quotes where a string needs quoting. The parsed content is unchanged, but a byte-level diff of vendored files will show the requoting.
* Add CNPG and Rook Ceph tabs to the Consensus and Persist dashboards
    * [materialize-monitoring#509](https://github.com/MaterializeInc/materialize-monitoring/pull/509)
    * Materialize Consensus has a new Database Internals tab for metadata databases on CloudNativePG, and Materialize Persist a new Object Store Internals tab for persist buckets on Ceph run by Rook. Each appears only when the dependency is scraped — a `PodMonitor` for the CNPG cluster, or Rook's manager and `rook-ceph-exporter` `ServiceMonitor`s — and has a picker, shown only inside that tab's section, for which cluster serves the environment.
* Rename docs reference/internal to reference/development
    * [materialize-monitoring#498](https://github.com/MaterializeInc/materialize-monitoring/pull/498)
* Size the gateway for the series it holds, and keep its memory limiter behind the GC
    * [materialize-monitoring#496](https://github.com/MaterializeInc/materialize-monitoring/pull/496)
    * The alloy-gateway's default memory is now 2Gi, request and limit, up from 768Mi. The old size was set when the gateway carried logs only. A gateway holds about 200MiB plus 2.6KiB per series it scrapes, and below this it ran its garbage collector constantly. Installs that set `alloy-gateway.alloy.resources` keep their own values; check them against the sizing note in `values.yaml`.
    * The gateway's `GOMEMLIMIT` is now 80% of its memory limit, set with `AUTOMEMLIMIT: "0.8"` in `alloy-gateway.alloy.extraEnv`, instead of a fixed `600MiB`. An explicit `GOMEMLIMIT` there still takes precedence and does not follow the limit. A list that sets neither falls back to Alloy's own 90%.
    * The gateway's memory limiter now refuses data only above 85% of its memory limit, instead of about 60%. The garbage collector now acts before scrapes are refused.
    * The gateway's autoscaler now scales down only after an hour of low CPU, one pod per ten minutes.
* Alert on a gateway refusing its scrapes, and stop reading the gaps as a stall
    * [materialize-monitoring#493](https://github.com/MaterializeInc/materialize-monitoring/pull/493)
    * New default alert `alloy-gateway-refusing-scrapes` (warning). It fires when an alloy-gateway pod's memory limiter has been discarding its scrapes for 15 minutes. While it fires, every target that pod scrapes is missing from the metrics store. It is a LogQL rule, so it needs the bundled Loki ruler.
    * `clusterd-not-receiving-commands` no longer fires on a healthy replica whose scrapes are missing. It now needs at least two scraped samples in its window.
* Let alerts read recorded series, and split persist-failures by dependency
    * [materialize-monitoring#483](https://github.com/MaterializeInc/materialize-monitoring/pull/483)
    * Alerts can read the normalized `ext:*` recorded series. Such an alert installs wherever any recording rule producing what it reads installs, and Common Alerts lists what each one reads.
    * **`persist-failures` is split.** Three new alerts join the default set:
        * `consensus-unreachable` (critical) fires when no call to the metadata database has succeeded for five minutes, or a cloud provider reports it down.
        * `consensus-failures` (warning) fires on ten minutes of indeterminate metadata-database failures.
        * `blob-failures` (warning) fires on ten minutes of failed object-storage calls, by operation.
    * `persist-failures` now covers only persist's own failures: compaction, read leases, state updates, columnar validation and statistics. It no longer fires on a failing metadata database or object store, or on `mz_persist_cmd_failed_count`. It remains outside the default set.
    * A metric destination filtering by `minMetricImportance` now receives `ext:consensus_up`, and no longer receives `mz_persist_blob_failures` or `mz_persist_cmd_failed_count`, which no bundled rule reads any more.
* Record the normalized ext:consensus_* series, with a producer for the registry's rules: branch
    * [materialize-monitoring#475](https://github.com/MaterializeInc/materialize-monitoring/pull/475)
    * New recording rules record the metadata (consensus) database as normalized `ext:consensus_*` series, listed on the new Recorded Series reference page. They install wherever `rules.enabled` is true and their source is present; no selection is needed.
        * `ext:consensus_up` and `ext:consensus_commit_latency_seconds:p99` come from Materialize's own calls, carry `flavor="persist"` and `namespace`, and need no configuration.
        * `ext:consensus_up`, `ext:consensus_storage_used_ratio` and `ext:consensus_xid_used_ratio` from the CloudWatch, Cloud Monitoring and Azure Monitor pulls carry `flavor` (`rds`, `cloudsql`, `azure-postgres`) and `resource`, where the provider publishes each.
    * New value `externalDependencies.consensus`, a list of `{flavor, resourceId}` naming which databases a provider pull watches are a metadata database. The provider-sourced `ext:consensus_*` series record only these, so a pull that also watches Grafana's database no longer needs to be told apart by hand. The render warns when a pull watches databases and none is named.
    * `rules.capabilities` gains three derived capabilities, `cloudwatch`, `cloud-monitoring` and `azure-monitor`, present when the matching `pipeline.metrics.provider.*` pull is enabled.
* dashboards: say object, freshness, and orphaned instead of collection, lag, and leaked
    * [materialize-monitoring#435](https://github.com/MaterializeInc/materialize-monitoring/pull/435)
    * Dashboard panels now use Materialize's product terms: _object_ for collection, _freshness_ for lag, and _orphaned_ for leaked persist data. Several panel titles on `env-top`, `env-upgrade`, `env-persist`, and `env-consensus` changed accordingly; dashboard UIDs and queries did not.

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Release mzmon-lib (shared library) v0.13.0
        * [materialize-monitoring#484](https://github.com/MaterializeInc/materialize-monitoring/pull/484)
    * Port the Terraform render check to Rust
        * [materialize-monitoring#506](https://github.com/MaterializeInc/materialize-monitoring/pull/506)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#520](https://github.com/MaterializeInc/materialize-monitoring/pull/520)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#521](https://github.com/MaterializeInc/materialize-monitoring/pull/521)
    * Update Rust crate hyper to v1.12.0
        * [materialize-monitoring#507](https://github.com/MaterializeInc/materialize-monitoring/pull/507)
        * [`v1.12.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1120-2026-10-06)
    * Update Rust crate jsonschema to v0.58.6
        * [materialize-monitoring#505](https://github.com/MaterializeInc/materialize-monitoring/pull/505)
        * [`v0.58.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0586---2026-10-06)
    * Update Rust crate tokio to v1.53.2
        * [materialize-monitoring#490](https://github.com/MaterializeInc/materialize-monitoring/pull/490)
        * [`v1.53.2`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.2): Tokio v1.53.2
    * Write the chart README badge in release PRs, and collapse dependency rollups
        * [materialize-monitoring#489](https://github.com/MaterializeInc/materialize-monitoring/pull/489)
        * Dependency rollups in `CHANGELOG.md` (`Included <component> @ vPREV..vNEW`) collapse the PRs nested under them in a `<details>`.
    * Update Rust crate jsonschema to v0.58.5
        * [materialize-monitoring#486](https://github.com/MaterializeInc/materialize-monitoring/pull/486)
        * [`v0.58.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0585---2026-10-02)
    * Release mzmon-lib (shared library) v0.12.0
        * [materialize-monitoring#295](https://github.com/MaterializeInc/materialize-monitoring/pull/295)
    * Google Cloud metrics: export over OTLP to the Telemetry API, typed
        * [materialize-monitoring#474](https://github.com/MaterializeInc/materialize-monitoring/pull/474)
        * **Changed:** the Google Cloud metrics destination writes somewhere else. `googleCloudExporter` (Terraform `google_cloud_metrics`) now sends OTLP to Google's Telemetry API instead of using `otelcol.exporter.googlecloud`, and metrics land as `prometheus.googleapis.com/<name>/<kind>` instead of `workload.googleapis.com/mzmon/<name>`. **Cloud Monitoring dashboards, alerting policies and anything else reading the old metric types stop receiving data and have to be repointed.** The old types are not deleted.
            * **Enable the `telemetry.googleapis.com` API on the project before upgrading with this destination on.** Without it every export is refused, and nothing else fails. `roles/monitoring.metricWriter` is still the only role needed.
            * Metrics are billed per sample ingested instead of per byte, about $75 a month at `recommended` on a test install where the old export cost about $2,400.
            * Series carry the `prometheus_target` labels (`project_id`, `location`, `cluster`, `namespace`, `job`, `instance`) and `collected_by="materialize-monitoring"`.
            * Counter values start from zero at the gateway's first scrape, so they differ from Thanos; `rate()` and `increase()` agree.
            * New values `googleCloudExporter.project` and `googleCloudExporter.location` are needed only off GKE.
        * **Changed:** there is no metric prefix any more. `googleCloudExporter.prefix` is removed from the chart values, along with `instrumentation_library_labels`, `skip_create_descriptor` and `service_resource_labels`; setting any of them renders a warning and does nothing.
        * **Deprecated:** Terraform `google_cloud_metrics.prefix` is ignored and warns at plan time; remove it. There is no replacement, because the Telemetry API has no prefix to choose. Everything else in `google_cloud_metrics` is unchanged.
        * **Changed:** the gateway's scrapes honor metric metadata, so every OTLP destination (Google Cloud, Datadog, generic OTLP) receives typed metrics: counters as cumulative sums, histograms as histograms. Metric names in Datadog change accordingly. Thanos and other remote-write destinations are unchanged.
        * `alloy-gateway.alloy.stabilityLevel` now defaults to `experimental`, which the scrapes require; the chart refuses any other level.
        * The agent and gateway now run the Alloy v1.20.0 image their `image.tag` names. Since the bump to `v1.20.0-mz3`, a stale `image.digest` had kept both on Alloy v1.19.2.
        * `denyMetrics` entries match per Prometheus series against typed histograms: denying `foo_bucket` still keeps `foo_count` and `foo_sum`.
    * Update Rust crate hyper-util to v0.1.21
        * [materialize-monitoring#404](https://github.com/MaterializeInc/materialize-monitoring/pull/404)
        * [`v0.1.21`](https://redirect.github.com/hyperium/hyper-util/blob/HEAD/CHANGELOG.md#0121-2026-09-24)
    * Update Rust crate jsonschema to 0.58.0
        * [materialize-monitoring#407](https://github.com/MaterializeInc/materialize-monitoring/pull/407)
        * [`v0.58.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0582---2026-09-28)
        * [`v0.58.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0581---2026-09-26)
        * [`v0.58.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0580---2026-09-25)
    * Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
        * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
        * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.
    * docs: flatten reference/stable-metrics into reference, and reorder by use
        * [materialize-monitoring#442](https://github.com/MaterializeInc/materialize-monitoring/pull/442)

  </details>

## materialize-monitoring (Helm chart + Terraform module) v0.29.0

* Update docker.io/grafana/grafana Docker tag to v13.2.3
    * [materialize-monitoring#440](https://github.com/MaterializeInc/materialize-monitoring/pull/440)
    * [`v13.2.3`](https://redirect.github.com/grafana/grafana/blob/HEAD/CHANGELOG.md#1323-2026-09-29)
* dashboards: add Infrastructure Autoscaling and Karpenter
    * [materialize-monitoring#425](https://github.com/MaterializeInc/materialize-monitoring/pull/425)
    * Two new dashboards, installed by the default `infra-*` pattern: **Infrastructure Autoscaling** (`infra-autoscaling`), on every cloud, and **Karpenter** (`infra-karpenter`), which has data on EKS where Karpenter's ServiceMonitor is applied.
    * kube-state-metrics now publishes `kube_node_labels` for each provisioner's pool label, the instance type and the zone, set by the new default `kube-state-metrics.metricLabelsAllowlist`. An install that brings its own kube-state-metrics needs the same allowlist for the Node Pools tab.
* Re-enable the nginx Loki gateway so Grafana lists Loki rules
    * [materialize-monitoring#432](https://github.com/MaterializeInc/materialize-monitoring/pull/432)
    * The Loki gateway (nginx) is enabled by default, and Grafana's Loki datasource points at it: `connections.datasources.loki.url` defaults to `http://loki-gateway.<namespace>.svc:8080`. Grafana's alerting UI now lists the Loki ruler's rules and their state, read-only.
        * The gateway routes only Grafana's reads and the ruler's rule and alert state. Pushes, rule definitions, ring pages, flushes and deletes are refused.
        * A values file that sets `loki.gateway.enabled: false` now fails the render until `connections.datasources.loki.url` points at the query frontend (`http://loki-query-frontend.<namespace>.svc:3100`).
        * New `loki.gateway.nginxConfig.tls`: certificate paths for the gateway's listener and its connections to Loki. `profiles/mtls.values.yaml` and `mtls-phase2.values.yaml` set them; phase 2 also has Grafana present its certificate on the Loki datasource.
        * `loki-gateway` is added to `certificates.components.loki.services`.
        * Under `profiles/split-namespace.values.yaml`, `loki.networkPolicy.ingress.namespaceSelector` must admit the `grafana` namespace: it now governs Grafana's access to the gateway.
        * `profiles/registry/chainguard.values.yaml` pins the gateway's nginx tag to `1.31.6`. Under `profiles/registry/docker-hardened-images.values.yaml`, restate `loki.gateway.image.tag` to a variant your mirror holds.
    * The Terraform module's `logs_url` output is now the Loki gateway (`http://loki-gateway.<namespace>.svc.cluster.local:8080`), and `https` whenever `internal_tls` is not `off`. It was `http` under every `internal_tls` before, which was wrong for the TLS stages.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * dashboards: say object, freshness, and orphaned instead of collection, lag, and leaked
        * [materialize-monitoring#435](https://github.com/MaterializeInc/materialize-monitoring/pull/435)
        * Dashboard panels now use Materialize's product terms: _object_ for collection, _freshness_ for lag, and _orphaned_ for leaked persist data. Several panel titles on `env-top`, `env-upgrade`, `env-persist`, and `env-consensus` changed accordingly; dashboard UIDs and queries did not.

## materialize-monitoring (Helm chart + Terraform module) v0.28.0

* Render LogQL alerts from the query registry and deliver them to the Loki ruler
    * [materialize-monitoring#426](https://github.com/MaterializeInc/materialize-monitoring/pull/426)
    * Bundled log-derived alerts, evaluated by the Loki ruler. `materialize-panic`, `data-correctness-error` and `persist-filter-pushdown-violation` are in the default set. `trace-logging-enabled` installs when selected.
    * Every bundled `PrometheusRule` now carries `mzmon.materialize.cloud/flavor: promql` or `logql`. The alloy-gateway writes `logql` ones into the Loki ruler through its API, including a deployment's own. They install only where the ruler's rule store accepts writes; a `local` store, which a filesystem-only Loki gets, leaves them out with a render warning.
    * `thanos.ruler.autoImportPrometheusRules.labelSelector` defaults to `mzmon.materialize.cloud/flavor!: logql`. A replacement selector has to keep that key, or select `flavor: promql`. A cluster running a Prometheus Operator admission webhook has to exclude `flavor: logql` from it.
    * New `rules.logTenants`: the Loki tenants the log-derived rules are written into. Empty means `pipeline.logging.tenancy.staticTenant`. List them under `byEnvironment` tenancy.
    * The generated rule index moved from `pre-rendered/rules/prometheus/_index.yaml` to `pre-rendered/rules/_index.yaml`, and records each rule's `engine`.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * chore(deps): update rust crate tokio-rustls to v0.26.6
        * [materialize-monitoring#427](https://github.com/MaterializeInc/materialize-monitoring/pull/427)

## Container Images v0.7.0

* Update debian:13 Docker digest to 913f670
    * [materialize-monitoring#503](https://github.com/MaterializeInc/materialize-monitoring/pull/503)
* Update gcr.io/distroless/base-debian13 Docker digest to 389cad2
    * [materialize-monitoring#448](https://github.com/MaterializeInc/materialize-monitoring/pull/448)
* Update dependency grafana/alloy to v1.20.1
    * [materialize-monitoring#437](https://github.com/MaterializeInc/materialize-monitoring/pull/437)
    * [`v1.20.1`](https://redirect.github.com/grafana/alloy/releases/tag/v1.20.1)

## materialize-monitoring (Helm chart + Terraform module) v0.27.0

* Expose alerting rules, routing and receiver credentials through Terraform
    * [materialize-monitoring#424](https://github.com/MaterializeInc/materialize-monitoring/pull/424)
    * The Terraform module takes the chart's alerting configuration:
        * `alert_rules` sets which bundled rules install and their overrides, namespaces and infrastructure workload tiers.
        * `alerting` sets the routing preset, receivers, extra routes, inhibit rules, time intervals, templates and Alertmanager's `global` block.
    * `alerting_receiver_secrets` is new: a `sensitive` map the module turns into the `alertmanager-receivers` Secret, so receiver credentials stay out of the Helm values.
        * Receivers read each key as `/etc/alertmanager/secrets/alertmanager-receivers/<key>`, and the plan fails on a key the map does not set.
        * Leave it empty to manage that Secret some other way.
    * `alertmanager_namespace` is new: where that Secret is created. Set it to `alertmanager` under the chart's `split-namespace` profile.
* DEP-233 Pull instance availability from each cloud's monitoring API
    * [materialize-monitoring#422](https://github.com/MaterializeInc/materialize-monitoring/pull/422)
    * Pull what each cloud publishes about instance availability, off by default:
        * `pipeline.metrics.provider.cloudwatch.eks.clusters` pulls EC2 status checks for every node of the listed EKS clusters, their managed node groups' sizes, and the region's On-Demand vCPU usage. It needs `cloudwatch:GetMetricData`, `cloudwatch:ListMetrics`, `tag:GetResources` and `autoscaling:DescribeAutoScalingGroups`.
        * `pipeline.metrics.provider.gcp.compute.regions` pulls per-family CPU and local-SSD quota, usage against limit, and refusals. `roles/monitoring.viewer` already covers it.
        * `pipeline.metrics.provider.azure.aks.clusters` pulls the AKS cluster autoscaler's gauges and each node VM's availability. It needs Monitoring Reader on each cluster and its node resource group.
        * The new families (`aws_ec2_*`, `aws_autoscaling_*`, `aws_usage_*`, `stackdriver_compute_googleapis_com_location_*`, `azure_microsoft_containerservice_managedclusters_*` and `azure_microsoft_compute_virtualmachinescalesets_*`) take each provider's `metricImportance`.
* Run Grafana on a read-only root, and give every pod a securityContext
    * [materialize-monitoring#423](https://github.com/MaterializeInc/materialize-monitoring/pull/423)
    * **Grafana runs on a read-only root filesystem.** The chart mounts an `emptyDir` at `/tmp` through `grafana.extraEmptyDirMounts`. A values file that sets that list replaces the chart's, so it has to keep the `/tmp` entry; the render fails if it does not.
    * **Grafana's bundled datasource plugins stay at the image's versions.** `grafana.ini.plugins.preinstall_auto_update` defaults to `false`. Previously Grafana replaced Prometheus, Loki and the other bundled datasources with the newest release on grafana.com at every start.
    * **New render errors** when Grafana has a read-only root and nothing is mounted at `/tmp`, when preinstall auto-update is back on, or when `grafana.env.GF_AWS_PROFILES` is set without a mount at `/usr/share/grafana/.aws`. A warning fires when `grafana.containerSecurityContext.readOnlyRootFilesystem` is turned off.
    * **`RuntimeDefault` seccomp and a pod-level `securityContext`** on grafana-operator, every Thanos component, metrics-server, node-exporter and the pre-validate job, and seccomp on the Alloy containers. node-exporter drops every capability and forbids privilege escalation.
    * **grafana-operator requests resources** (10m CPU, 64Mi memory, 512Mi memory limit). It was BestEffort.
* dashboards: add Persist, Consensus and Cloud Provider dashboards
    * [materialize-monitoring#419](https://github.com/MaterializeInc/materialize-monitoring/pull/419)
    * Three new dashboards, installed by default: **Materialize Persist (Storage)** (`env-persist`) and **Materialize Consensus (Metadata)** (`env-consensus`), Materialize's own view of object storage and the metadata database, and **Infrastructure Cloud Provider** (`infra-cloud`), which draws the metrics collected by `pipeline.metrics.provider`.
    * **Infrastructure Networking** (`infra-net`) now shows its CNI and Security vendor rows. They were hidden on every cluster, which read as "No Dataplane Metrics".
    * About 50 persist and timestamp-oracle metric families now ship to destinations at `minMetricImportance: recommended`, and the cloud provider families named by `infra-cloud` join the `diagnostic` tier. `pipeline.metrics.provider.*.metricImportance` still decides every tier above `diagnostic`.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0

## materialize-monitoring (Helm chart + Terraform module) v0.26.0

* DEP-301 Pull Azure Monitor metrics into the gateway
    * [materialize-monitoring#417](https://github.com/MaterializeInc/materialize-monitoring/pull/417)
    * **New `pipeline.metrics.provider.azure`**, off by default.
        * It pulls a fixed, minimal set of PostgreSQL Flexible Server and Blob Storage metrics from Azure Monitor, for the servers and storage accounts listed under it. Nothing is discovered.
        * Join on `resourceName`. `instance` is `postgres`, `blob_capacity` or `blob_requests`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.** The identity needs Monitoring Reader on each named resource.
        * Workload identity needs both the `azure.workload.identity/client-id` annotation on `alloy-gateway.serviceAccount` and the `azure.workload.identity/use: "true"` label in `alloy-gateway.controller.podLabels`.
        * The Terraform module sets the label whenever the annotation is present.
    * **Azure families default to the `extended` tier**, like the other providers.
* Alert on freshness, hydration and replica health, split by who acts on it
    * [materialize-monitoring#418](https://github.com/MaterializeInc/materialize-monitoring/pull/418)
    * The default set gains ten alerting rules: `environmentd-down`, `environmentd-not-scraped`, `system-cluster-falling-behind`, `system-cluster-stale`, `system-cluster-hydration-stuck`, `system-cluster-memory-near-limit`, `cluster-replica-not-ready`, `cluster-hydration-stuck`, `cluster-memory-near-limit` and `cluster-replica-oomkilled`.
        * `cluster-falling-behind`, `cluster-stale`, `cluster-memory-high`, `cluster-cpu-high` and `source-disconnected` are new and install only when selected.
        * The user-cluster rules install as a third `PrometheusRule`, `<release>-materialize-workload-alerts`.
    * Every bundled alert carries an `audience` label, `platform` or `workload`, for routing with `alerting.routes.extra`. Alerts about a cluster also carry `cluster_name`.
    * `rules.overrides.<alert>` is new: it sets a rule's `for` and adds or replaces its labels. A deployment whose clusters take longer than an hour to hydrate should lengthen `cluster-hydration-stuck`'s `for`.
* Install the bundled alerting rules as PrometheusRules, gated by capability
    * [materialize-monitoring#408](https://github.com/MaterializeInc/materialize-monitoring/pull/408)
    * The chart now installs alerting rules. `rules.enabled`, default `true`, renders the bundled alerts as `PrometheusRule` resources, which the Thanos ruler evaluates.
        * Eighteen rules are in the default set; the rest install only when named in `rules.selected`.
        * A rule installs only where every capability it requires is present. Capabilities for what the chart deploys are derived; others, such as `crdb-dedicated` or `cilium`, are listed in `rules.capabilities`.
        * The names of the rules in the default set are now part of the committed surface.
    * `rules.capabilities`, `rules.selected`, `rules.disabled`, `rules.namespaces.{environment,operator,exclude}` and `rules.infraWorkloads.{core,important,nonessential,daemonset}` are new.
        * Environment namespaces default to `materialize.namespaces`, then to `materialize-system.namespace`. A deployment whose environments live elsewhere needs to set one of them, or environment-scoped rules match nothing.
        * `rules.infraWorkloads` says which infrastructure workloads the rules treat as core, important, non-essential, or on every node. The defaults cover common EKS and GKE add-ons and this chart's own collectors; list your cluster's own add-ons in the matching tier.
    * `materialize.deploymentMode` now decides the metric prefix the rules read on SQL-backed metrics: `mz_`, or `v2_mz_` for `cloud`. Any other value fails the render.
    * **Removed:** `config.rules.prometheus.enabled`, `config.rules.loki.enabled`, `config.rules.thanos.enabled` and `config.alerts.enabled`, which no template ever read. Use `rules.enabled`. A values file that still sets them renders with a warning.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
    * Adopt the registry's parameters in the alerts, fix what that exposed, and generate the rules
        * [materialize-monitoring#413](https://github.com/MaterializeInc/materialize-monitoring/pull/413)
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Add an alerting render context, capabilities and gen-rules to the query registry
        * [materialize-monitoring#412](https://github.com/MaterializeInc/materialize-monitoring/pull/412)

## Dashboards (Helm chart) v0.18.0

* dashboards: add Infrastructure Autoscaling and Karpenter
    * [materialize-monitoring#425](https://github.com/MaterializeInc/materialize-monitoring/pull/425)
    * Two new dashboards, installed by the default `infra-*` pattern: **Infrastructure Autoscaling** (`infra-autoscaling`), on every cloud, and **Karpenter** (`infra-karpenter`), which has data on EKS where Karpenter's ServiceMonitor is applied.
    * kube-state-metrics now publishes `kube_node_labels` for each provisioner's pool label, the instance type and the zone, set by the new default `kube-state-metrics.metricLabelsAllowlist`. An install that brings its own kube-state-metrics needs the same allowlist for the Node Pools tab.
* Render LogQL alerts from the query registry and deliver them to the Loki ruler
    * [materialize-monitoring#426](https://github.com/MaterializeInc/materialize-monitoring/pull/426)
    * Bundled log-derived alerts, evaluated by the Loki ruler. `materialize-panic`, `data-correctness-error` and `persist-filter-pushdown-violation` are in the default set. `trace-logging-enabled` installs when selected.
    * Every bundled `PrometheusRule` now carries `mzmon.materialize.cloud/flavor: promql` or `logql`. The alloy-gateway writes `logql` ones into the Loki ruler through its API, including a deployment's own. They install only where the ruler's rule store accepts writes; a `local` store, which a filesystem-only Loki gets, leaves them out with a render warning.
    * `thanos.ruler.autoImportPrometheusRules.labelSelector` defaults to `mzmon.materialize.cloud/flavor!: logql`. A replacement selector has to keep that key, or select `flavor: promql`. A cluster running a Prometheus Operator admission webhook has to exclude `flavor: logql` from it.
    * New `rules.logTenants`: the Loki tenants the log-derived rules are written into. Empty means `pipeline.logging.tenancy.staticTenant`. List them under `byEnvironment` tenancy.
    * The generated rule index moved from `pre-rendered/rules/prometheus/_index.yaml` to `pre-rendered/rules/_index.yaml`, and records each rule's `engine`.
* dashboards: add Persist, Consensus and Cloud Provider dashboards
    * [materialize-monitoring#419](https://github.com/MaterializeInc/materialize-monitoring/pull/419)
    * Three new dashboards, installed by default: **Materialize Persist (Storage)** (`env-persist`) and **Materialize Consensus (Metadata)** (`env-consensus`), Materialize's own view of object storage and the metadata database, and **Infrastructure Cloud Provider** (`infra-cloud`), which draws the metrics collected by `pipeline.metrics.provider`.
    * **Infrastructure Networking** (`infra-net`) now shows its CNI and Security vendor rows. They were hidden on every cluster, which read as "No Dataplane Metrics".
    * About 50 persist and timestamp-oracle metric families now ship to destinations at `minMetricImportance: recommended`, and the cloud provider families named by `infra-cloud` join the `diagnostic` tier. `pipeline.metrics.provider.*.metricImportance` still decides every tier above `diagnostic`.
* Alert on freshness, hydration and replica health, split by who acts on it
    * [materialize-monitoring#418](https://github.com/MaterializeInc/materialize-monitoring/pull/418)
    * The default set gains ten alerting rules: `environmentd-down`, `environmentd-not-scraped`, `system-cluster-falling-behind`, `system-cluster-stale`, `system-cluster-hydration-stuck`, `system-cluster-memory-near-limit`, `cluster-replica-not-ready`, `cluster-hydration-stuck`, `cluster-memory-near-limit` and `cluster-replica-oomkilled`.
        * `cluster-falling-behind`, `cluster-stale`, `cluster-memory-high`, `cluster-cpu-high` and `source-disconnected` are new and install only when selected.
        * The user-cluster rules install as a third `PrometheusRule`, `<release>-materialize-workload-alerts`.
    * Every bundled alert carries an `audience` label, `platform` or `workload`, for routing with `alerting.routes.extra`. Alerts about a cluster also carry `cluster_name`.
    * `rules.overrides.<alert>` is new: it sets a rule's `for` and adds or replaces its labels. A deployment whose clusters take longer than an hour to hydrate should lengthen `cluster-hydration-stuck`'s `for`.
* Install the bundled alerting rules as PrometheusRules, gated by capability
    * [materialize-monitoring#408](https://github.com/MaterializeInc/materialize-monitoring/pull/408)
    * The chart now installs alerting rules. `rules.enabled`, default `true`, renders the bundled alerts as `PrometheusRule` resources, which the Thanos ruler evaluates.
        * Eighteen rules are in the default set; the rest install only when named in `rules.selected`.
        * A rule installs only where every capability it requires is present. Capabilities for what the chart deploys are derived; others, such as `crdb-dedicated` or `cilium`, are listed in `rules.capabilities`.
        * The names of the rules in the default set are now part of the committed surface.
    * `rules.capabilities`, `rules.selected`, `rules.disabled`, `rules.namespaces.{environment,operator,exclude}` and `rules.infraWorkloads.{core,important,nonessential,daemonset}` are new.
        * Environment namespaces default to `materialize.namespaces`, then to `materialize-system.namespace`. A deployment whose environments live elsewhere needs to set one of them, or environment-scoped rules match nothing.
        * `rules.infraWorkloads` says which infrastructure workloads the rules treat as core, important, non-essential, or on every node. The defaults cover common EKS and GKE add-ons and this chart's own collectors; list your cluster's own add-ons in the matching tier.
    * `materialize.deploymentMode` now decides the metric prefix the rules read on SQL-backed metrics: `mz_`, or `v2_mz_` for `cloud`. Any other value fails the render.
    * **Removed:** `config.rules.prometheus.enabled`, `config.rules.loki.enabled`, `config.rules.thanos.enabled` and `config.alerts.enabled`, which no template ever read. Use `rules.enabled`. A values file that still sets them renders with a warning.
* Adopt the registry's parameters in the alerts, fix what that exposed, and generate the rules
    * [materialize-monitoring#413](https://github.com/MaterializeInc/materialize-monitoring/pull/413)

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate promql-parser to 0.11.0
        * [materialize-monitoring#428](https://github.com/MaterializeInc/materialize-monitoring/pull/428)
        * [`v0.11.0`](https://redirect.github.com/GreptimeTeam/promql-parser/releases/tag/v0.11.0)
    * chore(deps): update rust crate tokio-rustls to v0.26.6
        * [materialize-monitoring#427](https://github.com/MaterializeInc/materialize-monitoring/pull/427)
    * DEP-233 Pull instance availability from each cloud's monitoring API
        * [materialize-monitoring#422](https://github.com/MaterializeInc/materialize-monitoring/pull/422)
        * Pull what each cloud publishes about instance availability, off by default:
            * `pipeline.metrics.provider.cloudwatch.eks.clusters` pulls EC2 status checks for every node of the listed EKS clusters, their managed node groups' sizes, and the region's On-Demand vCPU usage. It needs `cloudwatch:GetMetricData`, `cloudwatch:ListMetrics`, `tag:GetResources` and `autoscaling:DescribeAutoScalingGroups`.
            * `pipeline.metrics.provider.gcp.compute.regions` pulls per-family CPU and local-SSD quota, usage against limit, and refusals. `roles/monitoring.viewer` already covers it.
            * `pipeline.metrics.provider.azure.aks.clusters` pulls the AKS cluster autoscaler's gauges and each node VM's availability. It needs Monitoring Reader on each cluster and its node resource group.
            * The new families (`aws_ec2_*`, `aws_autoscaling_*`, `aws_usage_*`, `stackdriver_compute_googleapis_com_location_*`, `azure_microsoft_containerservice_managedclusters_*` and `azure_microsoft_compute_virtualmachinescalesets_*`) take each provider's `metricImportance`.
    * DEP-301 Pull Azure Monitor metrics into the gateway
        * [materialize-monitoring#417](https://github.com/MaterializeInc/materialize-monitoring/pull/417)
        * **New `pipeline.metrics.provider.azure`**, off by default.
            * It pulls a fixed, minimal set of PostgreSQL Flexible Server and Blob Storage metrics from Azure Monitor, for the servers and storage accounts listed under it. Nothing is discovered.
            * Join on `resourceName`. `instance` is `postgres`, `blob_capacity` or `blob_requests`.
            * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
        * **Credentials come from the gateway pod's identity, never from values.** The identity needs Monitoring Reader on each named resource.
            * Workload identity needs both the `azure.workload.identity/client-id` annotation on `alloy-gateway.serviceAccount` and the `azure.workload.identity/use: "true"` label in `alloy-gateway.controller.podLabels`.
            * The Terraform module sets the label whenever the annotation is present.
        * **Azure families default to the `extended` tier**, like the other providers.
    * Add an alerting render context, capabilities and gen-rules to the query registry
        * [materialize-monitoring#412](https://github.com/MaterializeInc/materialize-monitoring/pull/412)

## materialize-monitoring (Helm chart + Terraform module) v0.25.1

* Update Helm release alloy to v1.13.0; bump to v0.25.1
    * [materialize-monitoring#409](https://github.com/MaterializeInc/materialize-monitoring/pull/409)
    * [`v1.13.0`](https://redirect.github.com/grafana/helm-charts/releases/tag/tempo-1.13.0)

## materialize-monitoring (Helm chart + Terraform module) v0.25.0

* DEP-229 Update thanos to v0.46.0 so its selectors stop matching Loki
    * [materialize-monitoring#402](https://github.com/MaterializeInc/materialize-monitoring/pull/402)
    * **Fixed: Thanos no longer selects Loki's pods.** Thanos's compactor, query-frontend and ruler selected on component and release name alone, which Loki's pods of the same names also carry.
        * **Node drains could not evict a Loki ruler.** Each was covered by both the `loki-ruler` and `thanos-ruler` PodDisruptionBudgets, and the eviction API refuses a pod with two. The Loki query frontend had the same problem wherever `thanos.queryFrontend.enabled` was set.
        * Thanos's NetworkPolicies, which allow all egress, also applied to the Loki ruler and compactor, so Loki's own egress rules did not restrict them.
        * Thanos Query no longer dials the Loki rulers' gRPC port, which logged a warning every five seconds per ruler.
    * **Upgrading needs one manual step.** Deployment and StatefulSet selectors are immutable, so the upgrade fails at the first Thanos workload unless those workloads are first deleted with `--cascade=orphan`. The pods keep running and are re-adopted without a restart, except in a workload whose template was changed outside Helm (usually by `kubectl rollout restart`), which rolls once. See [Upgrading](https://materializeinc.github.io/materialize-monitoring/operating/upgrading/#thanos-selectors-name-the-chart).
        * `kubectl -n monitoring delete statefulset,deployment -l app.kubernetes.io/part-of=thanos,app.kubernetes.io/instance=mzmon --cascade=orphan`
        * An upgrade that already failed on this recovers the same way, then runs again.
    * Resource names, pod labels, the Thanos image and the `thanos-thanos` ServiceAccount that workload identity bindings name are unchanged.
    * [`v0.46.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.46.0)
    * [`v0.45.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.45.0)
    * [`v0.44.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.44.0)
    * [`v0.43.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.43.0)
    * [`v0.42.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.42.0)
    * [`v0.41.1`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.41.1)
    * [`v0.41.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.41.0)
    * [`v0.40.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.40.0)
    * [`v0.39.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.39.0)
    * [`v0.38.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.38.0)
    * [`v0.37.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.37.0)
    * [`v0.36.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.36.0)
    * [`v0.35.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.35.0)
    * [`v0.34.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.34.0)
    * [`v0.33.1`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.33.1)
    * [`v0.33.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.33.0)
    * [`v0.32.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.32.0)
    * [`v0.31.0`](https://redirect.github.com/thanos-community/helm-charts/releases/tag/thanos-0.31.0)
* DEP-301 Pull CloudWatch and Cloud Monitoring metrics into the gateway
    * [materialize-monitoring#396](https://github.com/MaterializeInc/materialize-monitoring/pull/396)
    * **New `pipeline.metrics.provider.cloudwatch` and `pipeline.metrics.provider.gcp`**, both off by default.
        * They pull a fixed, minimal set of RDS and S3 metrics from CloudWatch, and of Cloud SQL and GCS metrics from Cloud Monitoring, for the resources listed under each. Nothing is discovered.
        * On CloudWatch series `instance` is the resource; join on `dimension_DBInstanceIdentifier` or `dimension_BucketName`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.**
        * CloudWatch needs `cloudwatch:GetMetricStatistics`, and `iam:ListAccountAliases` for the `account_alias` label, through IRSA, EKS Pod Identity, or static keys in the `mzmon-alloy-gateway-env` Secret.
        * GCP needs `roles/monitoring.viewer` through Workload Identity.
    * **Outside Google Cloud, a GCP pull needs `GOOGLE_APPLICATION_CREDENTIALS`.** With no credential at all, the exporter cannot start and the gateway fails to load.
    * **Provider families default to the `extended` tier.** They reach the bundled Thanos, and not a destination that filters at `recommended` or `essential`, unless `metricImportance` is raised.
    * **Provider data is minutes old.** Query it with `last_over_time(...[15m])` or wider. Each gateway restart leaves a gap in Cloud Monitoring series as long as that lag.
* Make both rulers' remote-write to the gateway work under the mTLS profiles
    * [materialize-monitoring#403](https://github.com/MaterializeInc/materialize-monitoring/pull/403)
    * Both rulers' remote-write to the gateway now works under `profiles/mtls.values.yaml` (Terraform: `internal_tls`), and the gateway now accepts rule results it had been rejecting for lacking `job` and `instance`. `ALERTS` and recording-rule results reach every metrics destination.
    * The Thanos ruler's remote-write ConfigMaps are renamed `thanos-ruler-remote-write-v2` and `thanos-ruler-remote-write-v2-tls`. A deployment that restates `thanos.ruler.extraVolumes` must use the new name; the render says which.
    * Installing with Helm directly: restart the Alloy gateway after upgrading, as for any pipeline change.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
    * Add an Alloy meta-monitoring dashboard, and fix infra-loki's level picker
        * [materialize-monitoring#397](https://github.com/MaterializeInc/materialize-monitoring/pull/397)
        * **New dashboard: Alloy Meta Monitoring** (`mz-mon-infra-alloy`), in the Meta Observability folder. Collector health, both pipelines hop by hop, ingest over log push, remote write and OTLP, component and configuration state with uptime, gateway clustering, resource limits including `GOMEMLIMIT`, Kubernetes events including the pre-install validation Jobs, and Alloy's own logs.
        * Fixed the Level picker on Loki Meta Monitoring, which offered only "All".
        * Metric tiers now include the Alloy families the new dashboard reads. `loki_source_file_read_bytes_total` leaves the tiers, and the generic Go runtime families it adds are `extended`, so a metered destination on the default tier does not receive every target's copy.
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate thiserror to v2.0.21
        * [materialize-monitoring#399](https://github.com/MaterializeInc/materialize-monitoring/pull/399)
        * [`v2.0.21`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.21)

## materialize-monitoring (Helm chart + Terraform module) v0.24.0

* DEP-226 Serve Alertmanager's API over TLS through the mTLS profiles
    * [materialize-monitoring#394](https://github.com/MaterializeInc/materialize-monitoring/pull/394)
    * Alertmanager can serve its API over TLS: `alerting.server.tls`, turned on by `profiles/mtls.values.yaml` (Terraform: `internal_tls`). Phase 2 verifies client certificates when given; the port stops there, like Loki's HTTP port.
    * The mTLS profiles now move both rulers, the probes, the config reloader, the ServiceMonitor and the Grafana datasource to TLS with it. Turning it on rolls Alertmanager, both rulers and every Loki component.
    * `amtool` inside the Alertmanager pod no longer needs `--alertmanager.url`.
* Make Alertmanager highly available, and configurable from `alerting`
    * [materialize-monitoring#393](https://github.com/MaterializeInc/materialize-monitoring/pull/393)
    * The bundled Alertmanager now runs two gossiping replicas, spread across zones and hardened. Clusters whose nodes carry no zone label need the `no-zone-spread` profile (Terraform: `min_zones = 0`).
    * Alertmanager's resources are renamed to `alertmanager` and start on new volumes; the orphaned `storage-<release>-alertmanager-0` PVC can be deleted.
    * **New `alerting` key** configures routing: `receivers` (Alertmanager's own receiver config plus a `class`), `preset`/`presets` (severity to class), and `routes.extra`. Receiver credentials are read from Secrets through `*_file` fields, and an inline one fails the render.
    * **New top-level `clusterName`** labels every log line, metric and alert as `cluster`, replacing setting `pipeline.env.CLUSTER_NAME` directly (Terraform's `cluster_name` now writes it). Give each cluster its own name.
    * Grafana gains an Alertmanager datasource, and Alertmanager's own metrics are scraped.
* DEP-216 Turn on both rule evaluators and wire them to Alertmanager
    * [materialize-monitoring#384](https://github.com/MaterializeInc/materialize-monitoring/pull/384)
    * **Thanos Ruler is now deployed by default** (`thanos.ruler.enabled: true`, 2 replicas). It runs stateless — no PersistentVolumeClaim — and remote-writes rule results to the alloy-gateway. Set `thanos.ruler.enabled: false` to keep the previous shape.
    * **Every `PrometheusRule` in the cluster is now evaluated and notified through the bundled Alertmanager.** This is the upstream import default. On a cluster running another rule owner, such as kube-prometheus-stack, set `thanos.ruler.autoImportPrometheusRules.labelSelector` to narrow the set.
    * **A new image is pulled by default:** `docker.io/alpine/kubectl`, for the rule-import sidecar. It must carry a shell and `curl`, so a distroless `kubectl` will crash-loop. The four `profiles/registry/` overlays already address it.
    * **The Loki ruler now notifies Alertmanager** (`loki.loki.rulerConfig.alertmanager_url`) and remote-writes recording-rule samples to the alloy-gateway. It previously did neither.
    * **`split-namespace` retargets both rulers** and opens Alertmanager to the ruler namespaces. The Loki ruler's own egress cannot be opened from values in Distributed mode — supply a NetworkPolicy for it, or set `loki.networkPolicy.enabled: false`.
    * The Terraform `storage_class` variable now also reaches `thanos.ruler`, so re-enabling its persistence picks up the class rather than silently missing it.
* Fall back to CLUSTER_NAME for the gateway's log cluster label
    * [materialize-monitoring#385](https://github.com/MaterializeInc/materialize-monitoring/pull/385)
* Add a Loki meta-monitoring dashboard, and split dashboards into their own chart
    * [materialize-monitoring#383](https://github.com/MaterializeInc/materialize-monitoring/pull/383)
    * **Dashboards now install from a separate chart.** `materialize-monitoring-dashboards` is a release of its own, installed beside `materialize-monitoring` in the same namespace. The umbrella chart no longer creates dashboards; a release that upgrades without installing the new chart will have its dashboards removed. Helm stores a release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set outgrew.
        * Terraform installs it automatically — set `enable_dashboards = false` to opt out.
        * `dashboards.selected` → the new chart's `selected`.
        * `dashboards.config.grafana.manifest.apiTarget` → the new chart's `grafana.apiTarget`.
        * `dashboards.config.datadog` is removed; it drove nothing.
        * The new chart cannot read the umbrella release's values, so `grafana.instanceSelector` and `grafana.folderUids` must match it. The umbrella chart's install notes print the folder UIDs.
        * Dashboard UIDs are unchanged, so saved links, playlists and alerts keep working.
    * **New dashboard: Loki Meta Monitoring** (`mz-mon-infra-loki`), in the Meta Observability folder. Ingest, queries, object storage, retention, and Loki's own logs.
    * **Fixed: the Loki canary and both memcached exporters were never scraped under `profiles/mtls`.** The subchart's single ServiceMonitor applied one `scheme` to every target, including three that only serve plaintext. They are now collected by a separate monitor, and carry `prometheus.io/service-monitor: "false"` plus `monitoring.materialize.cloud/scrape-scheme: plaintext` on their Services. Installs using mTLS gain `loki_canary_*` and `memcached_*` series that were previously absent.
    * New Terraform inputs: `enable_dashboards`, `dashboards_chart_version`, `dashboards_selected`, `dashboards_instance_selector`, `dashboards_allow_cross_namespace_import`.

### Dependencies

* Included Pipelines @ v0.12.0..v0.13.0
    * Reassemble and classify Rust panics, and parse tracing's plain text format
        * [materialize-monitoring#376](https://github.com/MaterializeInc/materialize-monitoring/pull/376)
        * Rust panics from Materialize services now arrive as a **single log entry** rather than one entry per line of the backtrace, carrying `level=CRITICAL` and `panic_thread` / `panic_location` as structured metadata. The `msg` names the source location and the panic message.
        * `balancerd` and `materialize-operator` logs now carry a parsed `level` and `target`. Both previously landed as `level="UNKNOWN"` for every line.
        * **React to this if you filter or size on log level.** Those services' `WARN` and `ERROR` lines are no longer swept into the `UNKNOWN` rate-limit bucket, which drops, so they now reach Loki reliably and ingested volume from the operator namespace rises. A saved query or alert matching `level="UNKNOWN"` on these services will stop matching.
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate jsonschema to 0.57.0
        * [materialize-monitoring#390](https://github.com/MaterializeInc/materialize-monitoring/pull/390)
        * [`v0.57.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0570---2026-09-22)

## Dashboards (Helm chart) v0.17.0

* Add an Alloy meta-monitoring dashboard, and fix infra-loki's level picker
    * [materialize-monitoring#397](https://github.com/MaterializeInc/materialize-monitoring/pull/397)
    * **New dashboard: Alloy Meta Monitoring** (`mz-mon-infra-alloy`), in the Meta Observability folder. Collector health, both pipelines hop by hop, ingest over log push, remote write and OTLP, component and configuration state with uptime, gateway clustering, resource limits including `GOMEMLIMIT`, Kubernetes events including the pre-install validation Jobs, and Alloy's own logs.
    * Fixed the Level picker on Loki Meta Monitoring, which offered only "All".
    * Metric tiers now include the Alloy families the new dashboard reads. `loki_source_file_read_bytes_total` leaves the tiers, and the generic Go runtime families it adds are `extended`, so a metered destination on the default tier does not receive every target's copy.
* Add a Loki meta-monitoring dashboard, and split dashboards into their own chart
    * [materialize-monitoring#383](https://github.com/MaterializeInc/materialize-monitoring/pull/383)
    * **Dashboards now install from a separate chart.** `materialize-monitoring-dashboards` is a release of its own, installed beside `materialize-monitoring` in the same namespace. The umbrella chart no longer creates dashboards; a release that upgrades without installing the new chart will have its dashboards removed. Helm stores a release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set outgrew.
        * Terraform installs it automatically — set `enable_dashboards = false` to opt out.
        * `dashboards.selected` → the new chart's `selected`.
        * `dashboards.config.grafana.manifest.apiTarget` → the new chart's `grafana.apiTarget`.
        * `dashboards.config.datadog` is removed; it drove nothing.
        * The new chart cannot read the umbrella release's values, so `grafana.instanceSelector` and `grafana.folderUids` must match it. The umbrella chart's install notes print the folder UIDs.
        * Dashboard UIDs are unchanged, so saved links, playlists and alerts keep working.
    * **New dashboard: Loki Meta Monitoring** (`mz-mon-infra-loki`), in the Meta Observability folder. Ingest, queries, object storage, retention, and Loki's own logs.
    * **Fixed: the Loki canary and both memcached exporters were never scraped under `profiles/mtls`.** The subchart's single ServiceMonitor applied one `scheme` to every target, including three that only serve plaintext. They are now collected by a separate monitor, and carry `prometheus.io/service-monitor: "false"` plus `monitoring.materialize.cloud/scrape-scheme: plaintext` on their Services. Installs using mTLS gain `loki_canary_*` and `memcached_*` series that were previously absent.
    * New Terraform inputs: `enable_dashboards`, `dashboards_chart_version`, `dashboards_selected`, `dashboards_instance_selector`, `dashboards_allow_cross_namespace_import`.

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * DEP-301 Pull CloudWatch and Cloud Monitoring metrics into the gateway
        * [materialize-monitoring#396](https://github.com/MaterializeInc/materialize-monitoring/pull/396)
        * **New `pipeline.metrics.provider.cloudwatch` and `pipeline.metrics.provider.gcp`**, both off by default.
            * They pull a fixed, minimal set of RDS and S3 metrics from CloudWatch, and of Cloud SQL and GCS metrics from Cloud Monitoring, for the resources listed under each. Nothing is discovered.
            * On CloudWatch series `instance` is the resource; join on `dimension_DBInstanceIdentifier` or `dimension_BucketName`.
            * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
        * **Credentials come from the gateway pod's identity, never from values.**
            * CloudWatch needs `cloudwatch:GetMetricStatistics`, and `iam:ListAccountAliases` for the `account_alias` label, through IRSA, EKS Pod Identity, or static keys in the `mzmon-alloy-gateway-env` Secret.
            * GCP needs `roles/monitoring.viewer` through Workload Identity.
        * **Outside Google Cloud, a GCP pull needs `GOOGLE_APPLICATION_CREDENTIALS`.** With no credential at all, the exporter cannot start and the gateway fails to load.
        * **Provider families default to the `extended` tier.** They reach the bundled Thanos, and not a destination that filters at `recommended` or `essential`, unless `metricImportance` is raised.
        * **Provider data is minutes old.** Query it with `last_over_time(...[15m])` or wider. Each gateway restart leaves a gap in Cloud Monitoring series as long as that lag.
    * Update Rust crate thiserror to v2.0.21
        * [materialize-monitoring#399](https://github.com/MaterializeInc/materialize-monitoring/pull/399)
        * [`v2.0.21`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.21)
    * Update Rust crate jsonschema to 0.57.0
        * [materialize-monitoring#390](https://github.com/MaterializeInc/materialize-monitoring/pull/390)
        * [`v0.57.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0570---2026-09-22)
    * Fall back to CLUSTER_NAME for the gateway's log cluster label
        * [materialize-monitoring#385](https://github.com/MaterializeInc/materialize-monitoring/pull/385)
    * Reassemble and classify Rust panics, and parse tracing's plain text format
        * [materialize-monitoring#376](https://github.com/MaterializeInc/materialize-monitoring/pull/376)
        * Rust panics from Materialize services now arrive as a **single log entry** rather than one entry per line of the backtrace, carrying `level=CRITICAL` and `panic_thread` / `panic_location` as structured metadata. The `msg` names the source location and the panic message.
        * `balancerd` and `materialize-operator` logs now carry a parsed `level` and `target`. Both previously landed as `level="UNKNOWN"` for every line.
        * **React to this if you filter or size on log level.** Those services' `WARN` and `ERROR` lines are no longer swept into the `UNKNOWN` rate-limit bucket, which drops, so they now reach Loki reliably and ingested volume from the operator namespace rises. A saved query or alert matching `level="UNKNOWN"` on these services will stop matching.

## materialize-monitoring (Helm chart + Terraform module) v0.23.0

* Clean up GrafanaFolder on uninstall
    * [materialize-monitoring#375](https://github.com/MaterializeInc/materialize-monitoring/pull/375)
    * Fixed an uninstall hang introduced in v0.22.0: the `pre-delete` cleanup hook did not delete `GrafanaFolder` resources, so their grafana-operator finalizers outlived the operator and left the release namespace stuck in `Terminating`. Installs that already hit this can recover by clearing the finalizers by hand — see [Uninstalling](https://materializeinc.github.io/materialize-monitoring/operating/uninstalling/#recovering-a-stuck-teardown).
* Upgrade helm-unittest to v1.1.2 and pin it for Renovate
    * [materialize-monitoring#373](https://github.com/MaterializeInc/materialize-monitoring/pull/373)
* DEP-211 Add infra-net dashboard, and the CNI collection it needs
    * [materialize-monitoring#366](https://github.com/MaterializeInc/materialize-monitoring/pull/366)

### Dependencies

* Included Dashboards @ v0.16.0..v0.17.0
* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0

## Container Images v0.6.0

* chore(deps): update dependency grafana/alloy to v1.20.0
    * [materialize-monitoring#406](https://github.com/MaterializeInc/materialize-monitoring/pull/406)
    * [`v1.20.0`](https://redirect.github.com/grafana/alloy/releases/tag/v1.20.0)
* Update debian:13 Docker digest to 9cc0800
    * [materialize-monitoring#379](https://github.com/MaterializeInc/materialize-monitoring/pull/379)

## materialize-monitoring (Helm chart + Terraform module) v0.22.0

* Update docker.io/grafana/grafana Docker tag to v13.2.2
    * [materialize-monitoring#359](https://github.com/MaterializeInc/materialize-monitoring/pull/359)
    * [`v13.2.2`](https://redirect.github.com/grafana/grafana/releases/tag/v13.2.2): 13.2.2
* Update docker.io/grafana/grafana Docker tag to v13.2.1
    * [materialize-monitoring#321](https://github.com/MaterializeInc/materialize-monitoring/pull/321)
    * [`v13.2.1`](https://redirect.github.com/grafana/grafana/compare/v13.2.0...v13.2.1)
* Move the chart's alloy image to v1.19.2-mz3
    * [materialize-monitoring#348](https://github.com/MaterializeInc/materialize-monitoring/pull/348)
    * The bundled Alloy image moves from `v1.18.1-mz2` to `v1.19.2-mz3`, which is Alloy v1.19.2 on a rebased distroless base. This is an Alloy minor upgrade for anyone who has not overridden `alloy-agent.image` / `alloy-gateway.image`; see the [Alloy v1.19 release notes](https://github.com/grafana/alloy/releases/tag/v1.19.0).
* Add Dashboard Folders; Update tags
    * [materialize-monitoring#329](https://github.com/MaterializeInc/materialize-monitoring/pull/329)
    * Added several GrafanaFolder resources (default enabled: mzmon-infra, mzmon-materialize, mzmon-meta-o11y)
    * Changed monitoring tag to mzmon within dashboards

### Dependencies

* Included Dashboards @ v0.15.0..v0.16.0
    * Show total lag in env-top / env-upgrade
        * [materialize-monitoring#312](https://github.com/MaterializeInc/materialize-monitoring/pull/312)
        * Add new queries around max lag (materialize.compute.freshness.lag_total_by_cluster, materialize.generations.lag.total)
        * Show max lag as new panels (including per-cluster breakdown) in env-top and env-upgrade dashboards
* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate clap to v4.6.7
        * [materialize-monitoring#355](https://github.com/MaterializeInc/materialize-monitoring/pull/355)
        * [`v4.6.7`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.6...clap_complete-v4.6.7)
    * Update Rust crate rustls to v0.23.45
        * [materialize-monitoring#349](https://github.com/MaterializeInc/materialize-monitoring/pull/349)
    * Update Rust crate jsonschema to 0.56.0
        * [materialize-monitoring#267](https://github.com/MaterializeInc/materialize-monitoring/pull/267)
        * [`v0.56.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0560---2026-09-10)
        * [`v0.55.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0551---2026-09-08)
        * [`v0.55.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0550---2026-09-06)
        * [`v0.54.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0540---2026-09-06)
        * [`v0.53.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0530---2026-09-02)
        * [`v0.52.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0521---2026-08-30)
        * [`v0.52.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0520---2026-08-26)
        * [`v0.51.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0510---2026-08-23)
        * [`v0.50.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0501---2026-08-22)
        * [`v0.50.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0500---2026-08-20)
    * Update Rust crate reqwest to v0.13.5
        * [materialize-monitoring#335](https://github.com/MaterializeInc/materialize-monitoring/pull/335)
        * [`v0.13.5`](https://redirect.github.com/seanmonstar/reqwest/blob/HEAD/CHANGELOG.md#v0135)
    * Update Rust crate rustls to v0.23.44
        * [materialize-monitoring#332](https://github.com/MaterializeInc/materialize-monitoring/pull/332)
    * Update Rust crate tokio-rustls to v0.26.5
        * [materialize-monitoring#326](https://github.com/MaterializeInc/materialize-monitoring/pull/326)
    * Add some sample prose in heather's voice
        * [materialize-monitoring#331](https://github.com/MaterializeInc/materialize-monitoring/pull/331)
    * Update Rust crate indexmap to v2.14.2
        * [materialize-monitoring#328](https://github.com/MaterializeInc/materialize-monitoring/pull/328)
        * [`v2.14.2`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2142-2026-09-04)

## Dashboards (Helm chart) v0.16.0

* DEP-211 Add infra-net dashboard, and the CNI collection it needs
    * [materialize-monitoring#366](https://github.com/MaterializeInc/materialize-monitoring/pull/366)
* Add Dashboard Folders; Update tags
    * [materialize-monitoring#329](https://github.com/MaterializeInc/materialize-monitoring/pull/329)
    * Added several GrafanaFolder resources (default enabled: mzmon-infra, mzmon-materialize, mzmon-meta-o11y)
    * Changed monitoring tag to mzmon within dashboards
* Show total lag in env-top / env-upgrade
    * [materialize-monitoring#312](https://github.com/MaterializeInc/materialize-monitoring/pull/312)
    * Add new queries around max lag (materialize.compute.freshness.lag_total_by_cluster, materialize.generations.lag.total)
    * Show max lag as new panels (including per-cluster breakdown) in env-top and env-upgrade dashboards

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate clap to v4.6.7
        * [materialize-monitoring#355](https://github.com/MaterializeInc/materialize-monitoring/pull/355)
        * [`v4.6.7`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.6...clap_complete-v4.6.7)
    * Update Rust crate rustls to v0.23.45
        * [materialize-monitoring#349](https://github.com/MaterializeInc/materialize-monitoring/pull/349)
    * Update Rust crate jsonschema to 0.56.0
        * [materialize-monitoring#267](https://github.com/MaterializeInc/materialize-monitoring/pull/267)
        * [`v0.56.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0560---2026-09-10)
        * [`v0.55.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0551---2026-09-08)
        * [`v0.55.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0550---2026-09-06)
        * [`v0.54.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0540---2026-09-06)
        * [`v0.53.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0530---2026-09-02)
        * [`v0.52.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0521---2026-08-30)
        * [`v0.52.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0520---2026-08-26)
        * [`v0.51.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0510---2026-08-23)
        * [`v0.50.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0501---2026-08-22)
        * [`v0.50.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0500---2026-08-20)
    * Update Rust crate reqwest to v0.13.5
        * [materialize-monitoring#335](https://github.com/MaterializeInc/materialize-monitoring/pull/335)
        * [`v0.13.5`](https://redirect.github.com/seanmonstar/reqwest/blob/HEAD/CHANGELOG.md#v0135)
    * Update Rust crate rustls to v0.23.44
        * [materialize-monitoring#332](https://github.com/MaterializeInc/materialize-monitoring/pull/332)
    * Update Rust crate tokio-rustls to v0.26.5
        * [materialize-monitoring#326](https://github.com/MaterializeInc/materialize-monitoring/pull/326)
    * Add some sample prose in heather's voice
        * [materialize-monitoring#331](https://github.com/MaterializeInc/materialize-monitoring/pull/331)
    * Update Rust crate indexmap to v2.14.2
        * [materialize-monitoring#328](https://github.com/MaterializeInc/materialize-monitoring/pull/328)
        * [`v2.14.2`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2142-2026-09-04)

## Dashboards v0.15.0

* DEP-242 Add infra-nodes dashboard
    * [materialize-monitoring#311](https://github.com/MaterializeInc/materialize-monitoring/pull/311)
    * Adds an infra-nodes dashboard that is installed by default

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate indexmap to v2.14.1
        * [materialize-monitoring#309](https://github.com/MaterializeInc/materialize-monitoring/pull/309)
        * [`v2.14.1`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2141-2026-08-28)

## materialize-monitoring (Helm chart + Terraform module) v0.21.0

* DEP-242 Add infra-nodes dashboard
    * [materialize-monitoring#311](https://github.com/MaterializeInc/materialize-monitoring/pull/311)
    * Adds an infra-nodes dashboard that is installed by default
* DEP-209 Add Infrastructure Logs & Events Dashboard
    * [materialize-monitoring#307](https://github.com/MaterializeInc/materialize-monitoring/pull/307)
    * Adds new infra-logs dashboard that is enabled by default

### Dependencies

* Included Dashboards @ v0.15.0..v0.16.0
* Included Pipelines @ v0.12.0..v0.13.0
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate indexmap to v2.14.1
        * [materialize-monitoring#309](https://github.com/MaterializeInc/materialize-monitoring/pull/309)
        * [`v2.14.1`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2141-2026-08-28)
    * Update Rust crate hyper to v1.11.1
        * [materialize-monitoring#302](https://github.com/MaterializeInc/materialize-monitoring/pull/302)
        * [`v1.11.1`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1111-2026-08-27)

## Pipelines v0.13.0

* Exempt kernel key IDs, and keep only the shadow filter's own matches (DEP-313)
    * [materialize-monitoring#808](https://github.com/MaterializeInc/materialize-monitoring/pull/808)
    * The secret filter no longer redacts a public key's hex identifier or fingerprint, such as the subject key identifier in the kernel's boot message `Loaded X.509 cert '…'` or after openssl's `X509v3 Subject Key Identifier`.
    * In shadow mode, the gateway stores a copy only for a line the shadow filter itself redacted. A line that already carried a `<redacted:…>` placeholder, such as Loki's log of a query that searched for one, is no longer stored as a shadow match.
* Alert when kube-state-metrics, cAdvisor or node-exporter is not scraped (CLO-429)
    * [materialize-monitoring#762](https://github.com/MaterializeInc/materialize-monitoring/pull/762)
* Tune the ingest rules and the card-number skip on install data (DEP-313)
    * [materialize-monitoring#757](https://github.com/MaterializeInc/materialize-monitoring/pull/757)
* Add a Compliance tab to Alloy Meta Monitoring (DEP-316)
    * [materialize-monitoring#756](https://github.com/MaterializeInc/materialize-monitoring/pull/756)
* Take the gateway's OTLP tenant from a proxy's client-certificate header
    * [materialize-monitoring#755](https://github.com/MaterializeInc/materialize-monitoring/pull/755)
    * Added `pipeline.gateway.clientCertificateTenancy`, which takes each OTLP request's tenant from the client certificate a TLS-terminating proxy verified. It reads an AWS Application Load Balancer's, nginx's, or Envoy's header. It's off by default and meant for Materialize's control plane.
    * The custom-sources entry point for OTLP metrics is now `otelcol.processor.transform.localTenant.input`. The previous entry point, `inputMetricProcessor`, still works.
* Replace payment card numbers at the gateway with stage.luhn (DEP-310)
    * [materialize-monitoring#749](https://github.com/MaterializeInc/materialize-monitoring/pull/749)
    * The gateway replaces payment card numbers in log lines with `<redacted:luhn>`, in every secret-filter mode. Epoch timestamps in milliseconds, microseconds, and nanoseconds are exempt, and so are JSON numbers, so a JSON line stays JSON. `loki_process_custom_luhn_redacted_lines_total` counts the changed lines by stream.
* Add the call-home heartbeat and the alerts metric tier (DEP-281, DEP-282)
    * [materialize-monitoring#746](https://github.com/MaterializeInc/materialize-monitoring/pull/746)
    * `minMetricImportance` takes two narrower tiers above `essential`: `heartbeat`, the call-home heartbeat, and `alerts`, which adds `ALERTS`. A destination at `alerts` forwards alert state without any other metric.
    * `ALERTS` moves from the `essential` tier to `alerts`. `essential` and every wider tier still include it, so no destination stops receiving it.
    * The chart installs a `PrometheusRule`, `<fullname>-mzmon-heartbeat`, recording the call-home heartbeat: `mzmon:heartbeat`, `mzmon:build_info:count`, `mzmon:node_uname_info:count`, `mzmon:environment_info`, `mzmon:cluster_created_timestamp_seconds`, `mzmon:rules:count`, and `mzmon:rule_evaluation_failures:rate5m`. Destinations at `essential` or wider receive these series too. It installs where the bundled Thanos and its ServiceMonitors are on.
    * `thanos` is a new derived rule capability, present when the chart runs Thanos and collects its metrics.
    * The `alloy` rule capability is also derived from a monitored Alloy gateway, so rules reading Alloy's own metrics install where only the gateway runs.
* Add an s3 log destination for write-once archives
    * [materialize-monitoring#702](https://github.com/MaterializeInc/materialize-monitoring/pull/702)
    * Added the `s3` type to `pipeline.destinations`. It archives logs to an S3 bucket or S3-compatible store through `otelcol.exporter.awss3`, and with Object Lock in compliance mode on the bucket, the archive is write-once. See "Archive logs to write-once storage" in Storing Logs.
    * Added `profiles/s3-worm.values.yaml`, which archives the gateway's logs to an S3 bucket with Object Lock, and a "Log compliance" page in Production best practices.
    * Added the `log-archive-drops` alert (`warning`, in the default set). It fires when an `s3` destination drops log records.
* Add secret-filter shadow mode behind a chart value (DEP-313)
    * [materialize-monitoring#690](https://github.com/MaterializeInc/materialize-monitoring/pull/690)
    * New value `pipeline.logging.secretFilter.mode`, `off` (default), `shadow`, or `on`, and a matching Terraform input `secret_filter`. `on` turns the gateway's secret filter on. `shadow` runs it in shadow mode. Shadow mode scans a copy of every log line and stores only the lines the filter would have redacted, already redacted, with the label `secretfilter="shadow"`. Nothing else that's stored changes. Shadow mode stores at most 100 shadow lines per second from each namespace, and they don't count against the gateway's other rate limits. Shadow mode costs the same CPU as turning the filter on, and nothing while it's off. For how to use it, see **Production best practices > Secret filtering**.
    * The `infra-alloy` dashboard's guard-drops panel treats everything the shadow branch drops as deliberate.
* Add the prometheus destination type and fold prometheusRemoteWrite onto it
    * [materialize-monitoring#692](https://github.com/MaterializeInc/materialize-monitoring/pull/692)
    * Added the `prometheus` type to `pipeline.destinations`. The bundled Thanos Receive is the default entry `thanos`.
    * **Deprecated:** `pipeline.metrics.gateway.destination.prometheusRemoteWrite`. Entries still apply as `prometheus` destinations and warn at render. Move each to `pipeline.destinations.<name>` with `type: prometheus`, with `minMetricImportance` under `metrics`; see "Upgrading from `prometheusRemoteWrite`" in Storing Metrics.
    * The bundled Thanos destination's environment variables are `GATEWAY_THANOS_DEST` and `GATEWAY_THANOS_DEST_METRICS_ALLOWLIST`, replacing `GATEWAY_PROM_DEST_THANOS` and `GATEWAY_UNFILTERED_PROM_METRICS_THANOS`. The gateway rolls once on upgrade.
    * `authType: oauth2` is no longer documented for remote write. It never rendered.
    * The Terraform module's `prometheus_remote_write` writes `pipeline.destinations` entries. Inputs and the credentials Secret are unchanged. Keys `loki`, `googleCloud`, `datadog`, `otlp`, and `destination` are refused, because they would merge into another destination.
* Stamp the level corpus's Loki line with the push time
    * [materialize-monitoring#693](https://github.com/MaterializeInc/materialize-monitoring/pull/693)
* Level the gateway's UNKNOWN lines by their shape
    * [materialize-monitoring#687](https://github.com/MaterializeInc/materialize-monitoring/pull/687)
    * Log lines that no parser levels are now leveled by shape where the shape carries one: klog prefixes, a leading level word, HTTP status, journald priority, panics, stack frames, and failure or warning words. On a measured AKS install, `UNKNOWN` fell from about 1.08M to about 17k lines a day. Queries that select `level="UNKNOWN"` match far fewer lines; dashboards that count `WARN` and above count klog `E` lines and keyword errors that were hidden in `UNKNOWN`.
    * The `levelheuristic` structured metadata names the detector that leveled an `UNKNOWN` line, or `none`, in place of `success` and `failed`.
    * The Alloy agent forwards journald's priority to the gateway as `journal_priority`, which the gateway drops after use.
* Ship the ingest secret-filter rules and a corpus harness on Alloy (DEP-311, DEP-312)
    * [materialize-monitoring#684](https://github.com/MaterializeInc/materialize-monitoring/pull/684)
    * The gateway's ConfigMap carries the secret filter's Gitleaks rules as `secretfilter-ingest.toml`. For what the filter does, how to turn it on, and why it's a backstop rather than the control, see **Production best practices > Secret filtering**. The rules add Materialize-specific patterns to Alloy's defaults: passwords in connection URLs and password fields, `Authorization` headers, presigned-URL signatures, truncated private keys, base64-encoded metadata URLs, and Materialize app passwords. The filter is still off by default; set `pipeline.env.GATEWAY_SECRETFILTER_RATE` and `pipeline.env.GATEWAY_SECRETFILTER_BULK_RATE` to `"1"` to scan.
* Run the ingest secret filter ahead of parsing, off by default (DEP-308)
    * [materialize-monitoring#682](https://github.com/MaterializeInc/materialize-monitoring/pull/682)
    * The gateway runs a secret filter (`loki.secretfilter`) on every log line before it parses the line, in two tiers: `DEBUG` and `TRACE`, and everything else. It ships **off**: every line passes through unscanned and is counted in `loki_secretfilter_entries_bypassed_total`. To scan with Alloy's bundled Gitleaks rules, set `pipeline.env.GATEWAY_SECRETFILTER_RATE` and `pipeline.env.GATEWAY_SECRETFILTER_BULK_RATE` to `"1"`. A found secret becomes `<redacted:RULE_ID>`.
    * The gateway's safety clamp and global rate limit report under `component_id="loki.process.inputPrefilter"` rather than `loki.process.inputProcessor`, so `loki_process_truncated_fields_total` and `loki_process_dropped_lines_total` series for those stages change `component_id`.
    * The gateway's debug tap (`sampleDebug`) no longer receives a raw copy of each pushed line; it still receives every line after processing.
* Add pipeline.destinations, a signal-agnostic destination map (DEP-124)
    * [materialize-monitoring#681](https://github.com/MaterializeInc/materialize-monitoring/pull/681)
    * Added `pipeline.destinations`, a map of named gateway destinations. Each log destination gets its own `loki.write` and queue, and can drop when its queue fills (`queue.blockOnOverflow: false`) instead of holding back the others.
    * The gateway's Loki writer is labeled `loki.write "loki"` instead of `loki.write "destination"`, so its `component_id` changes and the gateway rolls once on upgrade.
    * **Deprecated:** `pipeline.logging.gateway.destination.loki`. Keys set there still apply to `pipeline.destinations.loki` and warn at render. Move each key across, so `pipeline.logging.gateway.destination.loki.url` becomes `pipeline.destinations.loki.url`.
    * `pipeline.destinations.<name>.authType` accepts `none`, `basicAuth`, and `bearer`. The old values reference also listed `oauth2` for the Loki destination, which the gateway never rendered.
* Give recorded series and ALERTS a metric tier of their own
    * [materialize-monitoring#665](https://github.com/MaterializeInc/materialize-monitoring/pull/665)
    * Recorded series and `ALERTS` have metric tiers, so a destination below `minMetricImportance: all` receives them: `ALERTS` and `ext:consensus_up` at `essential`, and the other `ext:consensus_*` series at `recommended`.
        * The metrics a recording rule reads keep their own tier. The Thanos ruler reads them from the bundled Thanos, so keep the `thanos` destination at a tier that includes them. The render warns when it doesn't.
* Fold the Karpenter dashboard into Infrastructure Autoscaling
    * [materialize-monitoring#660](https://github.com/MaterializeInc/materialize-monitoring/pull/660)
    * **Breaking:** **Removed:** the Karpenter dashboard, `infra-karpenter` (`mz-mon-infra-karpenter`). Its panels are on Infrastructure Autoscaling (`mz-mon-infra-autoscaling`), as a Karpenter row on Overview, Node Pools, Pending Pods, and Cloud Capacity, and a new Karpenter tab.
        * No deprecation cycle: the dashboards component is pre-1.0, and no environment uses this dashboard yet.
        * A `selected` that names only `infra-karpenter` now matches nothing, which the chart refuses as a likely typo. Listed beside other stems, it is ignored.
        * Unchanged: `mz-mon-infra-autoscaling` keeps its name and folder, and every panel it already had.
    * Karpenter's counters and histograms read over the selected time range, as counts and percentiles, rather than as rates; the Events tab says when each thing happened.
    * Ten Karpenter metrics leave the `extended` metric tier because no panel reads them: `karpenter_cloudprovider_duration_seconds_bucket`, `karpenter_cluster_utilization_percent`, `karpenter_nodes_allocatable`, `karpenter_nodes_current_lifetime_seconds`, `karpenter_scheduler_queue_depth`, `karpenter_scheduler_scheduling_duration_seconds_bucket`, `karpenter_voluntary_disruption_consolidation_timeouts_total`, `karpenter_voluntary_disruption_decisions_total`, `karpenter_voluntary_disruption_eligible_nodes`, and `leader_election_master_status`.
        * A destination filtered at `extended` stops receiving them. The bundled Thanos receives every metric and is unaffected.
* Add the Materialize Ingress dashboard, and scrape the console
    * [materialize-monitoring#607](https://github.com/MaterializeInc/materialize-monitoring/pull/607)
    * Add the **Materialize Ingress (Balancer, Console)** dashboard (`env-ingress`)
        * Rate, errors, and latency for each hop users take into an environment: the cloud load balancer, balancerd, the console, and environmentd's SQL and HTTP APIs. Installed by default with `materialize-monitoring-dashboards`.
        * The Load Balancer tab draws what AWS, Google Cloud, or Azure reports about the load balancer in front of the environment, when `pipeline.metrics.provider` pulls it. Without a pull, the tab says how to add one.
        * The Balancer tab also shows balancerd's CPU and memory and, where a HorizontalPodAutoscaler scales it, the autoscaler's replicas, targets, and events.
        * balancerd's latency and server-side error panels need Materialize v26.50.0, and every console panel needs v26.49.0. On older versions they say so, and the SQL and HTTP API tab is unaffected. See [Compatibility](https://materializeinc.github.io/materialize-monitoring/reference/compatibility/#materialize-product).
    * Scrape the console's request metrics (`mz_console_*`)
        * A new PodMonitor collects them from each console pod's `internal-http` port. Configure it under `materialize.console.serviceMonitor`, the same shape as `materialize.balancerd.serviceMonitor`.
        * If you upgrade the Materialize operator before an environment, that environment's console scrape fails (`up` is 0) until the environment is upgraded too. Set `materialize.console.serviceMonitor.enabled` to `false` to skip it for that window.
        * The classic and Google Cloud Managed Prometheus downloads include a matching `console` scrape config.
* Bridge kube_mz_environment_info and the active generation from Materialize resources
    * [materialize-monitoring#650](https://github.com/MaterializeInc/materialize-monitoring/pull/650)
    * kube-state-metrics publishes `kube_mz_environment_info` and `kube_mz_environment_active_generation` from each `Materialize` resource:
        * `kube_mz_environment_info` carries `environment_id`, `environment_name`, and `environment_namespace`.
        * `kube_mz_environment_active_generation`'s value is the deployment generation the environment serves, which is also its `generation` label.
        * The kube-state-metrics ClusterRole gains list and watch on `materializes.materialize.cloud`. Turn the metrics off with `kube-state-metrics.customResourceState.enabled: false`.
    * The `metricRelabelings` that rename Materialize pod labels on `kube_pod_labels` match `(.+)`. If you override `kube-state-metrics.prometheus.monitor.http.metricRelabelings`, add `regex: (.+)` to each copy, or `kube_mz_environment_info` loses its `environment_id`.
* Alert on draining nodes, graded by what runs on them, with a runbook
    * [materialize-monitoring#640](https://github.com/MaterializeInc/materialize-monitoring/pull/640)
    * New alerts in the default set for draining nodes, meaning nodes that are cordoned or marked for removal by the cluster autoscaler or Karpenter:
        * `materialize-node-draining` (notice, after 10m), `materialize-node-drain-slow` (warning, after 2h), and `materialize-node-drain-stuck` (critical, after 24h), for each environmentd and clusterd pod on a draining node.
        * `node-drain-stuck` (warning, after 24h), for draining nodes that run no environmentd or clusterd. It fires a day into a GKE blue-green upgrade's wait on a node pool that runs no Materialize.
    * A Node drains runbook under Operating > Runbooks covers diagnosing a drain, moving Materialize off a node with a rollout, the GKE, EKS, and AKS node pools, and when to escalate to the node pool's owner. The new alerts link to it.
* Add a GCS section to the persist dashboard, and drop its always-zero storage series
    * [materialize-monitoring#625](https://github.com/MaterializeInc/materialize-monitoring/pull/625)
    * The Materialize Persist dashboard's Object Store Internals tab has a GCS section when the GCS Cloud Monitoring pull is on
        * Live data, objects, and average object size per bucket, their daily change, and the live, noncurrent, and soft-deleted split
    * The Materialize Persist dashboard's Storage tab no longer shows orphaned data or uploads in flight, which Materialize always reported as zero
        * `mz_persist_shard_usage_leaked_bytes` and `mz_persist_shard_usage_not_leaked_not_referenced_bytes` leave the extended metric tier
* Find GCP load balancers by their VPC network
    * [materialize-monitoring#571](https://github.com/MaterializeInc/materialize-monitoring/pull/571)
    * `pipeline.metrics.provider.gcp.loadBalancing.networks` lists VPC networks whose passthrough load balancers to pull, external or internal, beside the forwarding rules in `forwardingRules`. A rule either list names is pulled. Use it for a rule that cannot be named beforehand, such as one GKE makes for a Service the same release creates. On a network that holds only the cluster, as the Terraform wrappers create it, that is the cluster's load balancers and nothing else.
* Pull load balancer and NAT gateway metrics, and fill infra-net's Cloud Networking tab
    * [materialize-monitoring#552](https://github.com/MaterializeInc/materialize-monitoring/pull/552)
    * Six new cloud provider pulls cover the load balancers in front of the cluster and the NAT gateways its traffic leaves through. Each is off until resources are listed.
        * `pipeline.metrics.provider.cloudwatch.nlb.loadBalancers`: Network Load Balancers, each as `arn` with its `targetGroups`, for open and new connections, bytes, resets by sender, and healthy and unhealthy targets. An ARN or its CloudWatch form, such as `net/<name>/<id>`, is accepted; Application Load Balancers are refused.
        * `pipeline.metrics.provider.cloudwatch.natGateway.ids`: NAT gateway IDs, for port allocation errors, dropped packets, idle timeouts, and connections.
        * `pipeline.metrics.provider.gcp.loadBalancing.forwardingRules`: passthrough load balancer forwarding rules, external or internal, for packets and bytes in each direction.
        * `pipeline.metrics.provider.gcp.cloudNat.gateways`: Cloud NAT gateway names, for allocation failures, per-VM port use, open connections, and dropped packets by reason.
        * `pipeline.metrics.provider.azure.loadBalancer.clusters`: AKS cluster names, whose `kubernetes` and `kubernetes-internal` load balancers are pulled for data path availability, backend health probes, bytes, and new connections.
        * `pipeline.metrics.provider.azure.natGateway.names`: NAT gateway names, for data path availability, SNAT connections attempted and failed, and dropped packets.
    * The AWS pulls need only `cloudwatch:GetMetricStatistics`, and the GCP pulls only `roles/monitoring.viewer`, which the existing pulls already use. On Azure, the identity needs Monitoring Reader on the AKS cluster's node resource group and on each NAT gateway.
    * Series from the new pulls carry a `provider_pull` label, `up` included. Series from the existing pulls are unchanged.
    * The new families are tiered by each provider's `metricImportance`, like the existing provider families.
    * Infrastructure Networking's Cloud Networking tab draws the new pulls: target and backend health, connections, resets, traffic, and NAT port exhaustion. Each row renders only where its pull runs, with a note on how to turn on the rest. The two placeholder rows are gone.
* Lead the Loki, Alloy and environment overviews with firing alerts
    * [materialize-monitoring#551](https://github.com/MaterializeInc/materialize-monitoring/pull/551)
    * Loki Meta Monitoring, Alloy Meta Monitoring, and the Summary tab of Materialize Environment Overview now count the alerts firing about their subject, and list every alert firing or pending in an **Alerts** row. Each alert's name links to its entry under Common Alerts.
    * An alert count shows the current value. It reads zero only while the Thanos ruler, and every Loki rule group where a Loki ruler runs, are being evaluated and written back. Otherwise it's empty.
    * The `recommended` metric tier adds `loki_prometheus_rule_group_last_evaluation_timestamp_seconds`, `loki_prometheus_rule_group_interval_seconds`, `loki_ruler_wal_prometheus_remote_storage_highest_timestamp_in_seconds`, and `loki_ruler_wal_prometheus_remote_storage_queue_highest_sent_timestamp_seconds`.
* alerts: count memory-limiter exits as replica oom kills
    * [materialize-monitoring#555](https://github.com/MaterializeInc/materialize-monitoring/pull/555)
    * `cluster-replica-oomkilled` now also fires when clusterd's memory limiter kills a user cluster replica (exit code 167), not only on a kernel OOM kill. Expect it to fire more often on clusters with swap enabled.
* Truncate oversized log lines and add a development alert tier
    * [materialize-monitoring#549](https://github.com/MaterializeInc/materialize-monitoring/pull/549)
    * Oversized log lines are cut rather than dropped, and the cut line ends in a suffix that names the rule: `[TRUNCATED:SAFETYCLAMP]`, `[TRUNCATED:LINE]`, or `[TRUNCATED:FIELDS]`.
        * The agent and the gateway clamp every line to `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`). The gateway then cuts lines to `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), with a fixed `250KiB` backstop. Set either variable in `pipeline.env`, with a unit such as `512KiB`; a bare number stops Alloy from loading its configuration.
        * The gateway cuts label values to `2KiB` and structured metadata to a per-entry budget: `512B` for each key it sets, `16KiB` for `msg` and for keys a Loki push client sends, and `16KiB` held back for a push client's own structured metadata. Entries then fit Loki's default limits rather than being refused, as long as a push client's own structured metadata stays under `16KiB`.
        * A clamped JSON or logfmt line no longer parses, so it reaches Loki without its extracted fields.
    * `loki_process_dropped_lines_total` no longer reports the `too large` reason. Cuts count in `loki_process_truncated_fields_total`, labeled by `field`, which the default metric tier keeps.
    * Alloy Meta Monitoring: the **Truncated Lines** panel counts those cuts by `field`, beside the agents' CRI reassembly cuts.
    * Alerts can carry `audience: development`, for conditions the stack has already contained that the people who write the software can remove. An extra route on `audience="development"` sends them to a development channel, and `rules.overrides` accepts the value.
        * `oversized-log-lines` (`severity: notice`, not in the default set) fires when Alloy cut a log line in the past hour. Select it with `rules.selected`.
* Add a postgres_exporter subchart for the metadata and Grafana databases
    * [materialize-monitoring#540](https://github.com/MaterializeInc/materialize-monitoring/pull/540)
    * A `postgres-exporter` subchart (`prometheus-postgres-exporter` 8.2.0, `postgres_exporter` v0.20.1) watches PostgreSQL databases from the inside. It is off by default: enable it with `tags.postgres-exporter: true` and list the databases under `postgres-exporter.targets`. Credentials come from a `postgres-exporter` Secret you create. See the PostgreSQL exporter page for the Secret's shape and the least-privilege `pg_monitor` grant.
    * `externalDependencies.consensus` accepts `flavor: postgres`, with an exporter target's name as `resourceId`. The new `postgres` adapter records `ext:consensus_up`, `ext:consensus_connections_used_ratio`, `ext:consensus_xid_used_ratio`, `ext:consensus_database_bytes` (with a `database` label) and `ext:consensus_version_info` (with a `version` label) for that target.
    * `rules.capabilities` gains a derived capability, `postgres-exporter`, present when the exporter runs.
    * The Materialize Consensus (Metadata) dashboard's Database Internals tab has a PostgreSQL section, rendered where the exporter is scraped, with a Database picker.
* Add a Thanos meta-monitoring dashboard, with firing alerts on its Overview
    * [materialize-monitoring#525](https://github.com/MaterializeInc/materialize-monitoring/pull/525)
* Replace serde_yaml_ng with serde-saphyr
    * [materialize-monitoring#529](https://github.com/MaterializeInc/materialize-monitoring/pull/529)
    * Pre-rendered dashboards and the rules `_index.yaml` now use double quotes where a string needs quoting. The parsed content is unchanged, but a byte-level diff of vendored files will show the requoting.
* Add CNPG and Rook Ceph tabs to the Consensus and Persist dashboards
    * [materialize-monitoring#509](https://github.com/MaterializeInc/materialize-monitoring/pull/509)
    * Materialize Consensus has a new Database Internals tab for metadata databases on CloudNativePG, and Materialize Persist a new Object Store Internals tab for persist buckets on Ceph run by Rook. Each appears only when the dependency is scraped — a `PodMonitor` for the CNPG cluster, or Rook's manager and `rook-ceph-exporter` `ServiceMonitor`s — and has a picker, shown only inside that tab's section, for which cluster serves the environment.
* Size the gateway for the series it holds, and keep its memory limiter behind the GC
    * [materialize-monitoring#496](https://github.com/MaterializeInc/materialize-monitoring/pull/496)
    * The alloy-gateway's default memory is now 2Gi, request and limit, up from 768Mi. The old size was set when the gateway carried logs only. A gateway holds about 200MiB plus 2.6KiB per series it scrapes, and below this it ran its garbage collector constantly. Installs that set `alloy-gateway.alloy.resources` keep their own values; check them against the sizing note in `values.yaml`.
    * The gateway's `GOMEMLIMIT` is now 80% of its memory limit, set with `AUTOMEMLIMIT: "0.8"` in `alloy-gateway.alloy.extraEnv`, instead of a fixed `600MiB`. An explicit `GOMEMLIMIT` there still takes precedence and does not follow the limit. A list that sets neither falls back to Alloy's own 90%.
    * The gateway's memory limiter now refuses data only above 85% of its memory limit, instead of about 60%. The garbage collector now acts before scrapes are refused.
    * The gateway's autoscaler now scales down only after an hour of low CPU, one pod per ten minutes.
* Alert on a gateway refusing its scrapes, and stop reading the gaps as a stall
    * [materialize-monitoring#493](https://github.com/MaterializeInc/materialize-monitoring/pull/493)
    * New default alert `alloy-gateway-refusing-scrapes` (warning). It fires when an alloy-gateway pod's memory limiter has been discarding its scrapes for 15 minutes. While it fires, every target that pod scrapes is missing from the metrics store. It is a LogQL rule, so it needs the bundled Loki ruler.
    * `clusterd-not-receiving-commands` no longer fires on a healthy replica whose scrapes are missing. It now needs at least two scraped samples in its window.
* Let alerts read recorded series, and split persist-failures by dependency
    * [materialize-monitoring#483](https://github.com/MaterializeInc/materialize-monitoring/pull/483)
    * Alerts can read the normalized `ext:*` recorded series. Such an alert installs wherever any recording rule producing what it reads installs, and Common Alerts lists what each one reads.
    * **`persist-failures` is split.** Three new alerts join the default set:
        * `consensus-unreachable` (critical) fires when no call to the metadata database has succeeded for five minutes, or a cloud provider reports it down.
        * `consensus-failures` (warning) fires on ten minutes of indeterminate metadata-database failures.
        * `blob-failures` (warning) fires on ten minutes of failed object-storage calls, by operation.
    * `persist-failures` now covers only persist's own failures: compaction, read leases, state updates, columnar validation and statistics. It no longer fires on a failing metadata database or object store, or on `mz_persist_cmd_failed_count`. It remains outside the default set.
    * A metric destination filtering by `minMetricImportance` now receives `ext:consensus_up`, and no longer receives `mz_persist_blob_failures` or `mz_persist_cmd_failed_count`, which no bundled rule reads any more.
* Record the normalized ext:consensus_* series, with a producer for the registry's rules: branch
    * [materialize-monitoring#475](https://github.com/MaterializeInc/materialize-monitoring/pull/475)
    * New recording rules record the metadata (consensus) database as normalized `ext:consensus_*` series, listed on the new Recorded Series reference page. They install wherever `rules.enabled` is true and their source is present; no selection is needed.
        * `ext:consensus_up` and `ext:consensus_commit_latency_seconds:p99` come from Materialize's own calls, carry `flavor="persist"` and `namespace`, and need no configuration.
        * `ext:consensus_up`, `ext:consensus_storage_used_ratio` and `ext:consensus_xid_used_ratio` from the CloudWatch, Cloud Monitoring and Azure Monitor pulls carry `flavor` (`rds`, `cloudsql`, `azure-postgres`) and `resource`, where the provider publishes each.
    * New value `externalDependencies.consensus`, a list of `{flavor, resourceId}` naming which databases a provider pull watches are a metadata database. The provider-sourced `ext:consensus_*` series record only these, so a pull that also watches Grafana's database no longer needs to be told apart by hand. The render warns when a pull watches databases and none is named.
    * `rules.capabilities` gains three derived capabilities, `cloudwatch`, `cloud-monitoring` and `azure-monitor`, present when the matching `pipeline.metrics.provider.*` pull is enabled.
* Google Cloud metrics: export over OTLP to the Telemetry API, typed
    * [materialize-monitoring#474](https://github.com/MaterializeInc/materialize-monitoring/pull/474)
    * **Changed:** the Google Cloud metrics destination writes somewhere else. `googleCloudExporter` (Terraform `google_cloud_metrics`) now sends OTLP to Google's Telemetry API instead of using `otelcol.exporter.googlecloud`, and metrics land as `prometheus.googleapis.com/<name>/<kind>` instead of `workload.googleapis.com/mzmon/<name>`. **Cloud Monitoring dashboards, alerting policies and anything else reading the old metric types stop receiving data and have to be repointed.** The old types are not deleted.
        * **Enable the `telemetry.googleapis.com` API on the project before upgrading with this destination on.** Without it every export is refused, and nothing else fails. `roles/monitoring.metricWriter` is still the only role needed.
        * Metrics are billed per sample ingested instead of per byte, about $75 a month at `recommended` on a test install where the old export cost about $2,400.
        * Series carry the `prometheus_target` labels (`project_id`, `location`, `cluster`, `namespace`, `job`, `instance`) and `collected_by="materialize-monitoring"`.
        * Counter values start from zero at the gateway's first scrape, so they differ from Thanos; `rate()` and `increase()` agree.
        * New values `googleCloudExporter.project` and `googleCloudExporter.location` are needed only off GKE.
    * **Changed:** there is no metric prefix any more. `googleCloudExporter.prefix` is removed from the chart values, along with `instrumentation_library_labels`, `skip_create_descriptor` and `service_resource_labels`; setting any of them renders a warning and does nothing.
    * **Deprecated:** Terraform `google_cloud_metrics.prefix` is ignored and warns at plan time; remove it. There is no replacement, because the Telemetry API has no prefix to choose. Everything else in `google_cloud_metrics` is unchanged.
    * **Changed:** the gateway's scrapes honor metric metadata, so every OTLP destination (Google Cloud, Datadog, generic OTLP) receives typed metrics: counters as cumulative sums, histograms as histograms. Metric names in Datadog change accordingly. Thanos and other remote-write destinations are unchanged.
    * `alloy-gateway.alloy.stabilityLevel` now defaults to `experimental`, which the scrapes require; the chart refuses any other level.
    * The agent and gateway now run the Alloy v1.20.0 image their `image.tag` names. Since the bump to `v1.20.0-mz3`, a stale `image.digest` had kept both on Alloy v1.19.2.
    * `denyMetrics` entries match per Prometheus series against typed histograms: denying `foo_bucket` still keeps `foo_count` and `foo_sum`.
* docs: flatten reference/stable-metrics into reference, and reorder by use
    * [materialize-monitoring#442](https://github.com/MaterializeInc/materialize-monitoring/pull/442)
* dashboards: add Infrastructure Autoscaling and Karpenter
    * [materialize-monitoring#425](https://github.com/MaterializeInc/materialize-monitoring/pull/425)
    * Two new dashboards, installed by the default `infra-*` pattern: **Infrastructure Autoscaling** (`infra-autoscaling`), on every cloud, and **Karpenter** (`infra-karpenter`), which has data on EKS where Karpenter's ServiceMonitor is applied.
    * kube-state-metrics now publishes `kube_node_labels` for each provisioner's pool label, the instance type and the zone, set by the new default `kube-state-metrics.metricLabelsAllowlist`. An install that brings its own kube-state-metrics needs the same allowlist for the Node Pools tab.
* Render LogQL alerts from the query registry and deliver them to the Loki ruler
    * [materialize-monitoring#426](https://github.com/MaterializeInc/materialize-monitoring/pull/426)
    * Bundled log-derived alerts, evaluated by the Loki ruler. `materialize-panic`, `data-correctness-error` and `persist-filter-pushdown-violation` are in the default set. `trace-logging-enabled` installs when selected.
    * Every bundled `PrometheusRule` now carries `mzmon.materialize.cloud/flavor: promql` or `logql`. The alloy-gateway writes `logql` ones into the Loki ruler through its API, including a deployment's own. They install only where the ruler's rule store accepts writes; a `local` store, which a filesystem-only Loki gets, leaves them out with a render warning.
    * `thanos.ruler.autoImportPrometheusRules.labelSelector` defaults to `mzmon.materialize.cloud/flavor!: logql`. A replacement selector has to keep that key, or select `flavor: promql`. A cluster running a Prometheus Operator admission webhook has to exclude `flavor: logql` from it.
    * New `rules.logTenants`: the Loki tenants the log-derived rules are written into. Empty means `pipeline.logging.tenancy.staticTenant`. List them under `byEnvironment` tenancy.
    * The generated rule index moved from `pre-rendered/rules/prometheus/_index.yaml` to `pre-rendered/rules/_index.yaml`, and records each rule's `engine`.
* DEP-233 Pull instance availability from each cloud's monitoring API
    * [materialize-monitoring#422](https://github.com/MaterializeInc/materialize-monitoring/pull/422)
    * Pull what each cloud publishes about instance availability, off by default:
        * `pipeline.metrics.provider.cloudwatch.eks.clusters` pulls EC2 status checks for every node of the listed EKS clusters, their managed node groups' sizes, and the region's On-Demand vCPU usage. It needs `cloudwatch:GetMetricData`, `cloudwatch:ListMetrics`, `tag:GetResources` and `autoscaling:DescribeAutoScalingGroups`.
        * `pipeline.metrics.provider.gcp.compute.regions` pulls per-family CPU and local-SSD quota, usage against limit, and refusals. `roles/monitoring.viewer` already covers it.
        * `pipeline.metrics.provider.azure.aks.clusters` pulls the AKS cluster autoscaler's gauges and each node VM's availability. It needs Monitoring Reader on each cluster and its node resource group.
        * The new families (`aws_ec2_*`, `aws_autoscaling_*`, `aws_usage_*`, `stackdriver_compute_googleapis_com_location_*`, `azure_microsoft_containerservice_managedclusters_*` and `azure_microsoft_compute_virtualmachinescalesets_*`) take each provider's `metricImportance`.
* dashboards: add Persist, Consensus and Cloud Provider dashboards
    * [materialize-monitoring#419](https://github.com/MaterializeInc/materialize-monitoring/pull/419)
    * Three new dashboards, installed by default: **Materialize Persist (Storage)** (`env-persist`) and **Materialize Consensus (Metadata)** (`env-consensus`), Materialize's own view of object storage and the metadata database, and **Infrastructure Cloud Provider** (`infra-cloud`), which draws the metrics collected by `pipeline.metrics.provider`.
    * **Infrastructure Networking** (`infra-net`) now shows its CNI and Security vendor rows. They were hidden on every cluster, which read as "No Dataplane Metrics".
    * About 50 persist and timestamp-oracle metric families now ship to destinations at `minMetricImportance: recommended`, and the cloud provider families named by `infra-cloud` join the `diagnostic` tier. `pipeline.metrics.provider.*.metricImportance` still decides every tier above `diagnostic`.
* DEP-301 Pull Azure Monitor metrics into the gateway
    * [materialize-monitoring#417](https://github.com/MaterializeInc/materialize-monitoring/pull/417)
    * **New `pipeline.metrics.provider.azure`**, off by default.
        * It pulls a fixed, minimal set of PostgreSQL Flexible Server and Blob Storage metrics from Azure Monitor, for the servers and storage accounts listed under it. Nothing is discovered.
        * Join on `resourceName`. `instance` is `postgres`, `blob_capacity` or `blob_requests`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.** The identity needs Monitoring Reader on each named resource.
        * Workload identity needs both the `azure.workload.identity/client-id` annotation on `alloy-gateway.serviceAccount` and the `azure.workload.identity/use: "true"` label in `alloy-gateway.controller.podLabels`.
        * The Terraform module sets the label whenever the annotation is present.
    * **Azure families default to the `extended` tier**, like the other providers.
* Alert on freshness, hydration and replica health, split by who acts on it
    * [materialize-monitoring#418](https://github.com/MaterializeInc/materialize-monitoring/pull/418)
    * The default set gains ten alerting rules: `environmentd-down`, `environmentd-not-scraped`, `system-cluster-falling-behind`, `system-cluster-stale`, `system-cluster-hydration-stuck`, `system-cluster-memory-near-limit`, `cluster-replica-not-ready`, `cluster-hydration-stuck`, `cluster-memory-near-limit` and `cluster-replica-oomkilled`.
        * `cluster-falling-behind`, `cluster-stale`, `cluster-memory-high`, `cluster-cpu-high` and `source-disconnected` are new and install only when selected.
        * The user-cluster rules install as a third `PrometheusRule`, `<release>-materialize-workload-alerts`.
    * Every bundled alert carries an `audience` label, `platform` or `workload`, for routing with `alerting.routes.extra`. Alerts about a cluster also carry `cluster_name`.
    * `rules.overrides.<alert>` is new: it sets a rule's `for` and adds or replaces its labels. A deployment whose clusters take longer than an hour to hydrate should lengthen `cluster-hydration-stuck`'s `for`.
* Adopt the registry's parameters in the alerts, fix what that exposed, and generate the rules
    * [materialize-monitoring#413](https://github.com/MaterializeInc/materialize-monitoring/pull/413)
* Add an Alloy meta-monitoring dashboard, and fix infra-loki's level picker
    * [materialize-monitoring#397](https://github.com/MaterializeInc/materialize-monitoring/pull/397)
    * **New dashboard: Alloy Meta Monitoring** (`mz-mon-infra-alloy`), in the Meta Observability folder. Collector health, both pipelines hop by hop, ingest over log push, remote write and OTLP, component and configuration state with uptime, gateway clustering, resource limits including `GOMEMLIMIT`, Kubernetes events including the pre-install validation Jobs, and Alloy's own logs.
    * Fixed the Level picker on Loki Meta Monitoring, which offered only "All".
    * Metric tiers now include the Alloy families the new dashboard reads. `loki_source_file_read_bytes_total` leaves the tiers, and the generic Go runtime families it adds are `extended`, so a metered destination on the default tier does not receive every target's copy.
* DEP-301 Pull CloudWatch and Cloud Monitoring metrics into the gateway
    * [materialize-monitoring#396](https://github.com/MaterializeInc/materialize-monitoring/pull/396)
    * **New `pipeline.metrics.provider.cloudwatch` and `pipeline.metrics.provider.gcp`**, both off by default.
        * They pull a fixed, minimal set of RDS and S3 metrics from CloudWatch, and of Cloud SQL and GCS metrics from Cloud Monitoring, for the resources listed under each. Nothing is discovered.
        * On CloudWatch series `instance` is the resource; join on `dimension_DBInstanceIdentifier` or `dimension_BucketName`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.**
        * CloudWatch needs `cloudwatch:GetMetricStatistics`, and `iam:ListAccountAliases` for the `account_alias` label, through IRSA, EKS Pod Identity, or static keys in the `mzmon-alloy-gateway-env` Secret.
        * GCP needs `roles/monitoring.viewer` through Workload Identity.
    * **Outside Google Cloud, a GCP pull needs `GOOGLE_APPLICATION_CREDENTIALS`.** With no credential at all, the exporter cannot start and the gateway fails to load.
    * **Provider families default to the `extended` tier.** They reach the bundled Thanos, and not a destination that filters at `recommended` or `essential`, unless `metricImportance` is raised.
    * **Provider data is minutes old.** Query it with `last_over_time(...[15m])` or wider. Each gateway restart leaves a gap in Cloud Monitoring series as long as that lag.
* Fall back to CLUSTER_NAME for the gateway's log cluster label
    * [materialize-monitoring#385](https://github.com/MaterializeInc/materialize-monitoring/pull/385)
* Add a Loki meta-monitoring dashboard, and split dashboards into their own chart
    * [materialize-monitoring#383](https://github.com/MaterializeInc/materialize-monitoring/pull/383)
    * **Dashboards now install from a separate chart.** `materialize-monitoring-dashboards` is a release of its own, installed beside `materialize-monitoring` in the same namespace. The umbrella chart no longer creates dashboards; a release that upgrades without installing the new chart will have its dashboards removed. Helm stores a release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set outgrew.
        * Terraform installs it automatically — set `enable_dashboards = false` to opt out.
        * `dashboards.selected` → the new chart's `selected`.
        * `dashboards.config.grafana.manifest.apiTarget` → the new chart's `grafana.apiTarget`.
        * `dashboards.config.datadog` is removed; it drove nothing.
        * The new chart cannot read the umbrella release's values, so `grafana.instanceSelector` and `grafana.folderUids` must match it. The umbrella chart's install notes print the folder UIDs.
        * Dashboard UIDs are unchanged, so saved links, playlists and alerts keep working.
    * **New dashboard: Loki Meta Monitoring** (`mz-mon-infra-loki`), in the Meta Observability folder. Ingest, queries, object storage, retention, and Loki's own logs.
    * **Fixed: the Loki canary and both memcached exporters were never scraped under `profiles/mtls`.** The subchart's single ServiceMonitor applied one `scheme` to every target, including three that only serve plaintext. They are now collected by a separate monitor, and carry `prometheus.io/service-monitor: "false"` plus `monitoring.materialize.cloud/scrape-scheme: plaintext` on their Services. Installs using mTLS gain `loki_canary_*` and `memcached_*` series that were previously absent.
    * New Terraform inputs: `enable_dashboards`, `dashboards_chart_version`, `dashboards_selected`, `dashboards_instance_selector`, `dashboards_allow_cross_namespace_import`.
* Reassemble and classify Rust panics, and parse tracing's plain text format
    * [materialize-monitoring#376](https://github.com/MaterializeInc/materialize-monitoring/pull/376)
    * Rust panics from Materialize services now arrive as a **single log entry** rather than one entry per line of the backtrace, carrying `level=CRITICAL` and `panic_thread` / `panic_location` as structured metadata. The `msg` names the source location and the panic message.
    * `balancerd` and `materialize-operator` logs now carry a parsed `level` and `target`. Both previously landed as `level="UNKNOWN"` for every line.
    * **React to this if you filter or size on log level.** Those services' `WARN` and `ERROR` lines are no longer swept into the `UNKNOWN` rate-limit bucket, which drops, so they now reach Loki reliably and ingested volume from the operator namespace rises. A saved query or alert matching `level="UNKNOWN"` on these services will stop matching.
* DEP-211 Add infra-net dashboard, and the CNI collection it needs
    * [materialize-monitoring#366](https://github.com/MaterializeInc/materialize-monitoring/pull/366)
* DEP-242 Add infra-nodes dashboard
    * [materialize-monitoring#311](https://github.com/MaterializeInc/materialize-monitoring/pull/311)
    * Adds an infra-nodes dashboard that is installed by default

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.15.0..v0.16.0</summary>

    * Lock file maintenance (pep621)
        * [materialize-monitoring#752](https://github.com/MaterializeInc/materialize-monitoring/pull/752)
    * terraform: let Grafana serve a certificate from an existing Secret
        * [materialize-monitoring#827](https://github.com/MaterializeInc/materialize-monitoring/pull/827)
        * The Terraform module adds `grafana_external_tls_secret_name`, which makes Grafana serve its browser-facing certificate from an existing `kubernetes.io/tls` Secret instead of one issued through `issuer_ref`. Set it together with `grafana_external_dns_names`.
        * The chart adds `certificates.external.existingSecret`, which names a Secret that already holds Grafana's browser-facing certificate. The chart then issues none.
    * Update Rust crate rustls to v0.23.48
        * [materialize-monitoring#822](https://github.com/MaterializeInc/materialize-monitoring/pull/822)
    * Update Rust crate jsonschema to 0.64.0
        * [materialize-monitoring#804](https://github.com/MaterializeInc/materialize-monitoring/pull/804)
        * [`v0.64.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0641---2026-12-02)
        * [`v0.64.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0640---2026-12-01)
        * [`v0.63.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0632---2026-11-26)
        * [`v0.63.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0631---2026-11-23)
        * [`v0.63.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0630---2026-11-22)
        * [`v0.62.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0620---2026-11-21)
    * Update dependency filelock to v4.3.0 [SECURITY]
        * [materialize-monitoring#815](https://github.com/MaterializeInc/materialize-monitoring/pull/815)
        * [`v4.3.0`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.3.0)
        * [`v4.2.12`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.12)
        * [`v4.2.11`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.11)
        * [`v4.2.10`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.10)
        * [`v4.2.9`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.9)
        * [`v4.2.8`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.8)
        * [`v4.2.7`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.7)
        * [`v4.2.6`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.6)
        * [`v4.2.5`](https://redirect.github.com/tox-dev/filelock/releases/tag/4.2.5)
    * Update Rust crate hyper to v1.13.0
        * [materialize-monitoring#801](https://github.com/MaterializeInc/materialize-monitoring/pull/801)
        * [`v1.13.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1130-2026-11-23)
    * Update Rust crate anyhow to v1.0.105
        * [materialize-monitoring#795](https://github.com/MaterializeInc/materialize-monitoring/pull/795)
        * [`v1.0.105`](https://redirect.github.com/dtolnay/anyhow/releases/tag/1.0.105)
    * Update Rust crate kube to v4.2.1
        * [materialize-monitoring#796](https://github.com/MaterializeInc/materialize-monitoring/pull/796)
        * [`v4.2.1`](https://redirect.github.com/kube-rs/kube/releases/tag/4.2.1)
    * Add Terraform inputs for image registries, hardened images, and pull secrets
        * [materialize-monitoring#788](https://github.com/MaterializeInc/materialize-monitoring/pull/788)
        * The Terraform module adds `image_registries`, `hardened_images`, and `image_pull_secrets`, which apply the chart's `profiles/registry/` overlays without hand edits.
        * `profiles/registry/chainguard.values.yaml` now sets a release-line tag, such as `v0.42`, for every image. These tags float to each new patch. To hold a patch, set an exact `tag` that you have confirmed is in your Chainguard organization.
            * node-exporter and the postgres-exporter use `v1.13` and `v0.21`, one minor version ahead of the chart's pins, because Chainguard no longer publishes the pinned lines.
            * The profile now maps the Loki gateway's access-log exporter and the postgres-exporter.
            * The profile no longer moves the Thanos Ruler's rule-import sidecar, which stays on `docker.io/alpine/kubectl`.
        * `profiles/registry/pull-secret.values.yaml` now covers the postgres-exporter.
        * `grafana.plugins` works on hardened Grafana images. The docs no longer tell you to bake plugins into a derived image for that reason.
    * Update Rust crate clap to v4.6.10
        * [materialize-monitoring#778](https://github.com/MaterializeInc/materialize-monitoring/pull/778)
        * [`v4.6.10`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#4610---2026-11-24)
        * [`v4.6.9`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#469---2026-11-20)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#751](https://github.com/MaterializeInc/materialize-monitoring/pull/751)
    * Add mz-monitoring-benchmark, a load generator that impersonates Materialize
        * [materialize-monitoring#758](https://github.com/MaterializeInc/materialize-monitoring/pull/758)
    * Update Rust crate jsonschema to v0.61.2
        * [materialize-monitoring#748](https://github.com/MaterializeInc/materialize-monitoring/pull/748)
        * [`v0.61.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0612---2026-11-12)
    * Trust a private CA for outbound TLS (DEP-236)
        * [materialize-monitoring#744](https://github.com/MaterializeInc/materialize-monitoring/pull/744)
        * Trust a private CA for outbound TLS
            * Create a ConfigMap or a Secret named `mzmon-trust-bundle` to add your CAs to the roots Loki, Thanos, both Alloy roles, and Alertmanager trust for outbound connections, such as an S3-compatible store behind a private CA or a webhook behind a TLS-intercepting proxy. The ConfigMap mounts every key, which suits a trust-manager `Bundle`. The Secret mounts only its `ca.crt` key. Restart the pods after you create or change it. In-cluster mTLS hops are unaffected. See "Trust a private CA" on the Securing page.
            * With the Terraform module, pass the CAs as `trust_bundle_ca_pem`. The module creates the ConfigMap before it installs the release, and rolls the pods that read it when the PEM changes. Under the split-namespace profile, list the consumers' namespaces as `trust_bundle_namespaces`. Set `trust_bundle_enabled = true` when the PEM comes from a resource in the same apply.
            * Those pods gain `SSL_CERT_DIR` and two optional volumes, so they restart once on upgrade. The new defaults are in `global.extraEnv`, `global.extraVolumes`, `global.extraVolumeMounts`, Alloy's `controller.volumes.extra` and `alloy.mounts.extra`, and Alertmanager's `extraVolumes`, `extraVolumeMounts`, and `extraEnv`. If you replace one of those lists, restate the trust-bundle entries.
    * Update Rust crate zip to v9.5.1
        * [materialize-monitoring#735](https://github.com/MaterializeInc/materialize-monitoring/pull/735)
        * [`v9.5.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#951---2026-11-10)
    * Serve Grafana over HTTPS from its external certificate
        * [materialize-monitoring#739](https://github.com/MaterializeInc/materialize-monitoring/pull/739)
        * New `grafana-https` profile, for a Grafana behind an L4 load balancer: Grafana serves the certificate `certificates.external` issues, on Service port 443, and reloads it on renewal. The probes and Grafana's ServiceMonitor switch to HTTPS, and grafana-operator connects over HTTPS. New `connections.grafana.tls` sets how grafana-operator verifies Grafana's certificate. The render refuses an HTTPS Grafana that is missing its certificate files, an HTTPS probe, an HTTPS scrape, or an `https://` `root_url`.
        * The Terraform module serves Grafana over HTTPS whenever `grafana_external_dns_names` issues it a certificate, with `root_url` set to the first name. `grafana_url` becomes `https://`.
    * Update Rust crate rustls-pki-types to v1.16.0
        * [materialize-monitoring#736](https://github.com/MaterializeInc/materialize-monitoring/pull/736)
    * Update Rust crate zip to v9.5.0
        * [materialize-monitoring#704](https://github.com/MaterializeInc/materialize-monitoring/pull/704)
        * [`v9.5.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#950---2026-11-08)
        * [`v9.4.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#942---2026-11-07)
        * [`v9.4.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#941---2026-11-06)
        * [`v9.4.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#940---2026-11-05)
    * Update Rust crate uuid to v1.29.2
        * [materialize-monitoring#726](https://github.com/MaterializeInc/materialize-monitoring/pull/726)
        * [`v1.29.2`](https://redirect.github.com/uuid-rs/uuid/releases/tag/v1.29.2)
    * Default Thanos Receive to replication factor 2
        * [materialize-monitoring#727](https://github.com/MaterializeInc/materialize-monitoring/pull/727)
        * Thanos Receive's default replication factor is 2, down from 3, in the base values and every shipped profile. Thanos gives a factor of 2 a write quorum of 1, so Receive still survives the loss of one pod, and each pod holds two thirds of the series instead of all of them. The upgrade rolls the Receive StatefulSet one pod at a time. To keep a factor of 3, set `thanos.receive.extraArgs` to `["--receive.replication-factor=3"]`, restating any TLS flags your install carries. See "Thanos Receive: replication factor 2" on the upgrading page.
        * The render-time check no longer warns at replication factor 2, and its PodDisruptionBudget check uses Thanos's quorum of 1 at that factor.
    * Update Rust crate jsonschema to 0.61.0
        * [materialize-monitoring#721](https://github.com/MaterializeInc/materialize-monitoring/pull/721)
        * [`v0.61.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0610---2026-11-08)
    * Update Rust crate serde-saphyr to v2.1.1
        * [materialize-monitoring#703](https://github.com/MaterializeInc/materialize-monitoring/pull/703)
        * [`v2.1.1`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#211)
        * [`v2.1.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#210)
    * Update Rust crate uuid to v1.29.1
        * [materialize-monitoring#710](https://github.com/MaterializeInc/materialize-monitoring/pull/710)
        * [`v1.29.1`](https://redirect.github.com/uuid-rs/uuid/releases/tag/v1.29.1)
    * Update dependency virtualenv to v21.14.13 [SECURITY]
        * [materialize-monitoring#695](https://github.com/MaterializeInc/materialize-monitoring/pull/695)
        * [`v21.14.13`](https://redirect.github.com/pypa/virtualenv/releases/tag/21.14.13)
    * Port the otel exporters to pipeline.destinations
        * [materialize-monitoring#689](https://github.com/MaterializeInc/materialize-monitoring/pull/689)
        * Added the `googleCloud` and `datadog` types to `pipeline.destinations`, and `authType: headers` and `sigv4` to `otlp` destinations. Each destination has its own credentials, metric tier, queue, and log reduction.
        * **Deprecated:** `pipeline.metrics.gateway.destination.otel` and `pipeline.logging.gateway.destination.otel`. They still render as before and warn at render. Replace `otlpExporter`, `googleCloudExporter`, and `datadogExporter` with `pipeline.destinations` entries of type `otlp`, `googleCloud`, and `datadog`; see "Move off the deprecated `otel` block" in Storing Metrics.
        * Fixed `pipeline.metrics.gateway.destination.otel.auth.awsSigv4.roleArn`, which rendered an attribute Alloy refuses at load.
        * The Terraform module's `google_cloud_metrics`, `datadog_metrics`, and `otlp_metrics` write `pipeline.destinations` entries instead of the deprecated block. Inputs and the credentials Secret are unchanged. A Datadog site outside the US now gets its own metrics intake rather than the US one.
        * The `otel-metrics-fanout` and `otlp-metrics-honeycomb` profiles use `pipeline.destinations`.
    * Type loki.secretfilter and stage.luhn in the pipeline schema (DEP-307)
        * [materialize-monitoring#680](https://github.com/MaterializeInc/materialize-monitoring/pull/680)
        * The Alloy pipeline schema types the `loki.secretfilter` component and the `stage.luhn` stage of `loki.process`. `loki.secretfilter` requires a non-empty `redact_with`, and refuses `$SECRET_HASH` in it and `redact_percent`.
    * Update Rust crate zip to v9.3.0
        * [materialize-monitoring#671](https://github.com/MaterializeInc/materialize-monitoring/pull/671)
        * [`v9.3.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#930---2026-11-03)
        * [`v9.2.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#923---2026-11-03)
        * [`v9.2.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#922---2026-11-01)
    * Update Rust crate zip to v9.2.1
        * [materialize-monitoring#661](https://github.com/MaterializeInc/materialize-monitoring/pull/661)
        * [`v9.2.1`](https://redirect.github.com/zip-rs/zip2/releases/tag/v9.2.1)
    * Release mzmon-lib (shared library) v0.15.0
        * [materialize-monitoring#654](https://github.com/MaterializeInc/materialize-monitoring/pull/654)
    * Keep Cargo.lock in step with workspace version bumps
        * [materialize-monitoring#664](https://github.com/MaterializeInc/materialize-monitoring/pull/664)
    * Update Rust crate zip to v9.2.0
        * [materialize-monitoring#659](https://github.com/MaterializeInc/materialize-monitoring/pull/659)
        * [`v9.2.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#920---2026-10-31)
    * Regenerate locks
        * [materialize-monitoring#652](https://github.com/MaterializeInc/materialize-monitoring/pull/652)
    * Release mzmon-lib (shared library) v0.14.0
        * [materialize-monitoring#532](https://github.com/MaterializeInc/materialize-monitoring/pull/532)
    * Name the Datadog dashboard files datadog-<stem>.json, unblocking the dashboards release
        * [materialize-monitoring#633](https://github.com/MaterializeInc/materialize-monitoring/pull/633)
        * The Datadog dashboard downloads are named `datadog-<stem>.json`, such as `datadog-env-top.json`, so they no longer share a file name with the Grafana render of the same dashboard.
    * Datadog dashboards: port every env-top panel, with a parity ledger
        * [materialize-monitoring#630](https://github.com/MaterializeInc/materialize-monitoring/pull/630)
        * Datadog: `env-top`, the Materialize Environment Overview, holds the Grafana dashboard's panels, downloadable as JSON from the Available Dashboards page
            * Environment, namespace, cluster, and replica template variables. Pick one environment and the namespace it runs in: environments reuse cluster and replica ids, and the Kubernetes panels read the namespace.
            * The peek and Iceberg commit latency panels need percentiles enabled for their metrics in Datadog.
            * The Datadog dashboards page lists the panels it draws differently from Grafana or leaves out, such as the alert panels.
    * Build dev dependencies without debug info
        * [materialize-monitoring#632](https://github.com/MaterializeInc/materialize-monitoring/pull/632)
    * Update Rust crate jsonschema to 0.60.0
        * [materialize-monitoring#627](https://github.com/MaterializeInc/materialize-monitoring/pull/627)
        * [`v0.60.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0601---2026-10-23)
        * [`v0.60.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0600---2026-10-22)
    * Update Rust crate zip to v9 [SECURITY]
        * [materialize-monitoring#620](https://github.com/MaterializeInc/materialize-monitoring/pull/620)
        * [`v9.0.5`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#905---2026-10-17)
        * [`v9.0.4`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#904---2026-10-16)
        * [`v9.0.3`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#903---2026-10-13)
        * [`v9.0.2`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#902---2026-10-11)
        * [`v9.0.1`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#901---2026-10-10)
        * [`v9.0.0`](https://redirect.github.com/zip-rs/zip2/blob/HEAD/CHANGELOG.md#900---2026-10-08)
    * Datadog dashboards: split widget queries into bare queries and formulas
        * [materialize-monitoring#624](https://github.com/MaterializeInc/materialize-monitoring/pull/624)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#603](https://github.com/MaterializeInc/materialize-monitoring/pull/603)
    * Datadog dashboards: the build machinery and an env-top preview
        * [materialize-monitoring#587](https://github.com/MaterializeInc/materialize-monitoring/pull/587)
        * Datadog: a preview of the Materialize Environment Overview (`env-top`), with its cluster and replica counts, downloadable as JSON from the Available Dashboards page. Import it through Datadog's API or Terraform's `datadog_dashboard_json`, and pick one environment, because the counts merge environments when several are selected.
    * Render canonical label names from labels.yaml in the Materialize monitors (DEP-421)
        * [materialize-monitoring#582](https://github.com/MaterializeInc/materialize-monitoring/pull/582)
        * The Materialize PodMonitors, and the classic and Google Cloud Managed Prometheus scrape configs, add canonical label names beside the labels Materialize emits: `cluster_id`, `replica_id`, `cluster_name`, `cluster_size`, `replica_name`, `replica_size`, `object_name`, `object_type`, `collection_id` and `shard_id`. Each is copied only where it's absent, so it adds no series. [Canonical label names](https://materializeinc.github.io/materialize-monitoring/metrics/scraping/#canonical-labels) lists where each comes from.
        * **Deprecated:** the labels they're copied from. Both names stay on every series for at least 30 days after this release; move queries and alert routes to the canonical names.
            * `instance_id`, `compute_instance`, `compute_cluster_id` and `cluster_environmentd_materialize_cloud_cluster_id` are `cluster_id`
            * `compute_replica_id` and `cluster_environmentd_materialize_cloud_replica_id` are `replica_id`
            * `compute_cluster_name`, and `name` on `mz_cluster_info`, are `cluster_name`; `size` on `mz_cluster_info` is `cluster_size`
            * `name` and `size` on `mz_replica_info` are `replica_name` and `replica_size`
            * `name` and `type` on `mz_object_info` are `object_name` and `object_type`
            * `global_id` is `collection_id`, and `shard` is `shard_id`
        * If you replace `materialize.environmentd.serviceMonitor.metricEndpoints`, `materialize.environmentdSQL.serviceMonitor.metricEndpoints`, `materialize.clusterd.serviceMonitor.metricEndpoints` or `materialize-operator.serviceMonitor.metricEndpoints`, restate the default `metricRelabelings`, or those series lack the canonical labels.
    * Split the dashboards chart into one chart per Grafana folder
        * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
        * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
            * The Terraform module installs all three, with no variable changes.
            * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
            * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
            * Dashboard UIDs, titles, and links don't change.
    * Lock file maintenance (pep621)
        * [materialize-monitoring#592](https://github.com/MaterializeInc/materialize-monitoring/pull/592)
    * Update dependency uv_build to >=0.13,<0.14
        * [materialize-monitoring#527](https://github.com/MaterializeInc/materialize-monitoring/pull/527)
        * [`v0.13.1`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0131)
        * [`v0.13.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0130)
    * Update Rust crate jsonschema to 0.59.0
        * [materialize-monitoring#578](https://github.com/MaterializeInc/materialize-monitoring/pull/578)
        * [`v0.59.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0590---2026-10-16)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#567](https://github.com/MaterializeInc/materialize-monitoring/pull/567)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#568](https://github.com/MaterializeInc/materialize-monitoring/pull/568)
    * Update Rust crate rustls to v0.23.46
        * [materialize-monitoring#560](https://github.com/MaterializeInc/materialize-monitoring/pull/560)
    * Update Rust crate tokio to v1.53.3
        * [materialize-monitoring#557](https://github.com/MaterializeInc/materialize-monitoring/pull/557)
        * [`v1.53.3`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.3): Tokio v1.53.3
    * Update Rust crate serde-saphyr to v2
        * [materialize-monitoring#553](https://github.com/MaterializeInc/materialize-monitoring/pull/553)
        * [`v2.0.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#200-Unreleased)
    * Terraform: run the postgres-exporter and declare metadata databases
        * [materialize-monitoring#542](https://github.com/MaterializeInc/materialize-monitoring/pull/542)
        * The Terraform module runs the postgres-exporter with `enable_postgres_exporter = true`. It watches Grafana's database whenever the module configures one with a password, plus any database in `postgres_exporter_targets`, with passwords from `postgres_exporter_passwords`. The module creates the exporter's `postgres-exporter` Secret and rolls the exporter when a password changes.
        * The Terraform module takes `metadata_databases` (`flavor` and `resource_id`) for the metadata databases a provider pull watches, and a `metadata_database` flag on an exporter target. Both become `externalDependencies.consensus` entries.
        * `node_selector` and `tolerations` reach the postgres-exporter.
    * Release mzmon-lib (shared library) v0.13.0
        * [materialize-monitoring#484](https://github.com/MaterializeInc/materialize-monitoring/pull/484)
    * Port the Terraform render check to Rust
        * [materialize-monitoring#506](https://github.com/MaterializeInc/materialize-monitoring/pull/506)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#520](https://github.com/MaterializeInc/materialize-monitoring/pull/520)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#521](https://github.com/MaterializeInc/materialize-monitoring/pull/521)
    * Update Rust crate hyper to v1.12.0
        * [materialize-monitoring#507](https://github.com/MaterializeInc/materialize-monitoring/pull/507)
        * [`v1.12.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1120-2026-10-06)
    * Update Rust crate jsonschema to v0.58.6
        * [materialize-monitoring#505](https://github.com/MaterializeInc/materialize-monitoring/pull/505)
        * [`v0.58.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0586---2026-10-06)
    * Rename docs reference/internal to reference/development
        * [materialize-monitoring#498](https://github.com/MaterializeInc/materialize-monitoring/pull/498)
    * Update Rust crate tokio to v1.53.2
        * [materialize-monitoring#490](https://github.com/MaterializeInc/materialize-monitoring/pull/490)
        * [`v1.53.2`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.2): Tokio v1.53.2
    * Write the chart README badge in release PRs, and collapse dependency rollups
        * [materialize-monitoring#489](https://github.com/MaterializeInc/materialize-monitoring/pull/489)
        * Dependency rollups in `CHANGELOG.md` (`Included <component> @ vPREV..vNEW`) collapse the PRs nested under them in a `<details>`.
    * Update Rust crate jsonschema to v0.58.5
        * [materialize-monitoring#486](https://github.com/MaterializeInc/materialize-monitoring/pull/486)
        * [`v0.58.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0585---2026-10-02)
    * Release mzmon-lib (shared library) v0.12.0
        * [materialize-monitoring#295](https://github.com/MaterializeInc/materialize-monitoring/pull/295)
    * Update Rust crate hyper-util to v0.1.21
        * [materialize-monitoring#404](https://github.com/MaterializeInc/materialize-monitoring/pull/404)
        * [`v0.1.21`](https://redirect.github.com/hyperium/hyper-util/blob/HEAD/CHANGELOG.md#0121-2026-09-24)
    * Update Rust crate jsonschema to 0.58.0
        * [materialize-monitoring#407](https://github.com/MaterializeInc/materialize-monitoring/pull/407)
        * [`v0.58.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0582---2026-09-28)
        * [`v0.58.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0581---2026-09-26)
        * [`v0.58.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0580---2026-09-25)
    * Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
        * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
        * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.
    * dashboards: say object, freshness, and orphaned instead of collection, lag, and leaked
        * [materialize-monitoring#435](https://github.com/MaterializeInc/materialize-monitoring/pull/435)
        * Dashboard panels now use Materialize's product terms: _object_ for collection, _freshness_ for lag, and _orphaned_ for leaked persist data. Several panel titles on `env-top`, `env-upgrade`, `env-persist`, and `env-consensus` changed accordingly; dashboard UIDs and queries did not.
    * Update Rust crate promql-parser to 0.11.0
        * [materialize-monitoring#428](https://github.com/MaterializeInc/materialize-monitoring/pull/428)
        * [`v0.11.0`](https://redirect.github.com/GreptimeTeam/promql-parser/releases/tag/v0.11.0)
    * chore(deps): update rust crate tokio-rustls to v0.26.6
        * [materialize-monitoring#427](https://github.com/MaterializeInc/materialize-monitoring/pull/427)
    * Add an alerting render context, capabilities and gen-rules to the query registry
        * [materialize-monitoring#412](https://github.com/MaterializeInc/materialize-monitoring/pull/412)
    * Update Rust crate thiserror to v2.0.21
        * [materialize-monitoring#399](https://github.com/MaterializeInc/materialize-monitoring/pull/399)
        * [`v2.0.21`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.21)
    * Update Rust crate jsonschema to 0.57.0
        * [materialize-monitoring#390](https://github.com/MaterializeInc/materialize-monitoring/pull/390)
        * [`v0.57.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0570---2026-09-22)
    * Update Rust crate clap to v4.6.7
        * [materialize-monitoring#355](https://github.com/MaterializeInc/materialize-monitoring/pull/355)
        * [`v4.6.7`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.6...clap_complete-v4.6.7)
    * Update Rust crate rustls to v0.23.45
        * [materialize-monitoring#349](https://github.com/MaterializeInc/materialize-monitoring/pull/349)
    * Update Rust crate jsonschema to 0.56.0
        * [materialize-monitoring#267](https://github.com/MaterializeInc/materialize-monitoring/pull/267)
        * [`v0.56.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0560---2026-09-10)
        * [`v0.55.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0551---2026-09-08)
        * [`v0.55.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0550---2026-09-06)
        * [`v0.54.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0540---2026-09-06)
        * [`v0.53.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0530---2026-09-02)
        * [`v0.52.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0521---2026-08-30)
        * [`v0.52.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0520---2026-08-26)
        * [`v0.51.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0510---2026-08-23)
        * [`v0.50.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0501---2026-08-22)
        * [`v0.50.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0500---2026-08-20)
    * Update Rust crate reqwest to v0.13.5
        * [materialize-monitoring#335](https://github.com/MaterializeInc/materialize-monitoring/pull/335)
        * [`v0.13.5`](https://redirect.github.com/seanmonstar/reqwest/blob/HEAD/CHANGELOG.md#v0135)
    * Update Rust crate rustls to v0.23.44
        * [materialize-monitoring#332](https://github.com/MaterializeInc/materialize-monitoring/pull/332)
    * Update Rust crate tokio-rustls to v0.26.5
        * [materialize-monitoring#326](https://github.com/MaterializeInc/materialize-monitoring/pull/326)
    * Add some sample prose in heather's voice
        * [materialize-monitoring#331](https://github.com/MaterializeInc/materialize-monitoring/pull/331)
    * Add Dashboard Folders; Update tags
        * [materialize-monitoring#329](https://github.com/MaterializeInc/materialize-monitoring/pull/329)
        * Added several GrafanaFolder resources (default enabled: mzmon-infra, mzmon-materialize, mzmon-meta-o11y)
        * Changed monitoring tag to mzmon within dashboards
    * Update Rust crate indexmap to v2.14.2
        * [materialize-monitoring#328](https://github.com/MaterializeInc/materialize-monitoring/pull/328)
        * [`v2.14.2`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2142-2026-09-04)
    * Show total lag in env-top / env-upgrade
        * [materialize-monitoring#312](https://github.com/MaterializeInc/materialize-monitoring/pull/312)
        * Add new queries around max lag (materialize.compute.freshness.lag_total_by_cluster, materialize.generations.lag.total)
        * Show max lag as new panels (including per-cluster breakdown) in env-top and env-upgrade dashboards
    * Update Rust crate indexmap to v2.14.1
        * [materialize-monitoring#309](https://github.com/MaterializeInc/materialize-monitoring/pull/309)
        * [`v2.14.1`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2141-2026-08-28)
    * DEP-209 Add Infrastructure Logs & Events Dashboard
        * [materialize-monitoring#307](https://github.com/MaterializeInc/materialize-monitoring/pull/307)
        * Adds new infra-logs dashboard that is enabled by default
    * Update Rust crate hyper to v1.11.1
        * [materialize-monitoring#302](https://github.com/MaterializeInc/materialize-monitoring/pull/302)
        * [`v1.11.1`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1111-2026-08-27)

  </details>

## Container Images v0.5.0

* Update gcr.io/distroless/base-debian13 Docker digest to 0ebad35
    * [materialize-monitoring#340](https://github.com/MaterializeInc/materialize-monitoring/pull/340)

## Dashboards v0.14.0

* DEP-209 Add Infrastructure Logs & Events Dashboard
    * [materialize-monitoring#307](https://github.com/MaterializeInc/materialize-monitoring/pull/307)
    * Adds new infra-logs dashboard that is enabled by default

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Update Rust crate hyper to v1.11.1
        * [materialize-monitoring#302](https://github.com/MaterializeInc/materialize-monitoring/pull/302)
        * [`v1.11.1`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1111-2026-08-27)

## Prometheus Scrapers v0.5.0

* Render canonical label names from labels.yaml in the Materialize monitors (DEP-421)
    * [materialize-monitoring#582](https://github.com/MaterializeInc/materialize-monitoring/pull/582)
    * The Materialize PodMonitors, and the classic and Google Cloud Managed Prometheus scrape configs, add canonical label names beside the labels Materialize emits: `cluster_id`, `replica_id`, `cluster_name`, `cluster_size`, `replica_name`, `replica_size`, `object_name`, `object_type`, `collection_id` and `shard_id`. Each is copied only where it's absent, so it adds no series. [Canonical label names](https://materializeinc.github.io/materialize-monitoring/metrics/scraping/#canonical-labels) lists where each comes from.
    * **Deprecated:** the labels they're copied from. Both names stay on every series for at least 30 days after this release; move queries and alert routes to the canonical names.
        * `instance_id`, `compute_instance`, `compute_cluster_id` and `cluster_environmentd_materialize_cloud_cluster_id` are `cluster_id`
        * `compute_replica_id` and `cluster_environmentd_materialize_cloud_replica_id` are `replica_id`
        * `compute_cluster_name`, and `name` on `mz_cluster_info`, are `cluster_name`; `size` on `mz_cluster_info` is `cluster_size`
        * `name` and `size` on `mz_replica_info` are `replica_name` and `replica_size`
        * `name` and `type` on `mz_object_info` are `object_name` and `object_type`
        * `global_id` is `collection_id`, and `shard` is `shard_id`
    * If you replace `materialize.environmentd.serviceMonitor.metricEndpoints`, `materialize.environmentdSQL.serviceMonitor.metricEndpoints`, `materialize.clusterd.serviceMonitor.metricEndpoints` or `materialize-operator.serviceMonitor.metricEndpoints`, restate the default `metricRelabelings`, or those series lack the canonical labels.
* Rename docs reference/internal to reference/development
    * [materialize-monitoring#498](https://github.com/MaterializeInc/materialize-monitoring/pull/498)
* Thanos: datasource scrape interval, distinct SQL endpoint series, ruler on subchart remoteWrite
    * [materialize-monitoring#447](https://github.com/MaterializeInc/materialize-monitoring/pull/447)
    * The Thanos Grafana datasource now sets `jsonData.timeInterval` to the slower of `pipeline.metrics.kubelet.scrapeInterval` and `pipeline.metrics.kubeProxy.scrapeInterval` (60s by default), so `rate()` panels over cAdvisor and kube-proxy metrics draw continuously instead of as scattered points. Panels over faster-scraped metrics get a 60s minimum step. `connections.datasources.thanos.jsonData.timeInterval` overrides it, and the render warns when an override is shorter than the chart's value.
    * Series from the environmentd SQL `PodMonitor` (`/metrics/mz_compute`, `mz_frontier`, `mz_storage`, `mz_usage`) carry a new `metrics_path` label, so that job's `up` and `scrape_*` have one series per path rather than one shared series.
    * The Thanos ruler's stateless mode is now the subchart's `thanos.ruler.remoteWrite`, and the ruler no longer passes `--objstore.config-file` or runs a block shipper.
        * The remote-write configuration is a Secret, `thanos-ruler-remote-write-v2` or `-v2-tls`, named by `thanos.ruler.remoteWrite.secretName`; it was a ConfigMap mounted through `thanos.ruler.extraVolumes`. `profiles/mtls.values.yaml` now sets `secretName`.
        * `thanos.ruler.extraArgs` no longer carries `--remote-write.config-file`, and `extraVolumes` / `extraVolumeMounts` no longer carry a `remote-write` entry. A values override that still restates either now fails the render with what to remove. Terraform installs are unaffected; Helm installs upgrading with `--reuse-values` or a copied mTLS override need the entries dropped.
        * To write rule results elsewhere, name another Secret in `secretName`, or set `secretName: ""` with `createSecret: true` and the configuration in `config`.
* Re-enable the nginx Loki gateway so Grafana lists Loki rules
    * [materialize-monitoring#432](https://github.com/MaterializeInc/materialize-monitoring/pull/432)
    * The Loki gateway (nginx) is enabled by default, and Grafana's Loki datasource points at it: `connections.datasources.loki.url` defaults to `http://loki-gateway.<namespace>.svc:8080`. Grafana's alerting UI now lists the Loki ruler's rules and their state, read-only.
        * The gateway routes only Grafana's reads and the ruler's rule and alert state. Pushes, rule definitions, ring pages, flushes and deletes are refused.
        * A values file that sets `loki.gateway.enabled: false` now fails the render until `connections.datasources.loki.url` points at the query frontend (`http://loki-query-frontend.<namespace>.svc:3100`).
        * New `loki.gateway.nginxConfig.tls`: certificate paths for the gateway's listener and its connections to Loki. `profiles/mtls.values.yaml` and `mtls-phase2.values.yaml` set them; phase 2 also has Grafana present its certificate on the Loki datasource.
        * `loki-gateway` is added to `certificates.components.loki.services`.
        * Under `profiles/split-namespace.values.yaml`, `loki.networkPolicy.ingress.namespaceSelector` must admit the `grafana` namespace: it now governs Grafana's access to the gateway.
        * `profiles/registry/chainguard.values.yaml` pins the gateway's nginx tag to `1.31.6`. Under `profiles/registry/docker-hardened-images.values.yaml`, restate `loki.gateway.image.tag` to a variant your mirror holds.
    * The Terraform module's `logs_url` output is now the Loki gateway (`http://loki-gateway.<namespace>.svc.cluster.local:8080`), and `https` whenever `internal_tls` is not `off`. It was `http` under every `internal_tls` before, which was wrong for the TLS stages.
* Add a Loki meta-monitoring dashboard, and split dashboards into their own chart
    * [materialize-monitoring#383](https://github.com/MaterializeInc/materialize-monitoring/pull/383)
    * **Dashboards now install from a separate chart.** `materialize-monitoring-dashboards` is a release of its own, installed beside `materialize-monitoring` in the same namespace. The umbrella chart no longer creates dashboards; a release that upgrades without installing the new chart will have its dashboards removed. Helm stores a release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set outgrew.
        * Terraform installs it automatically — set `enable_dashboards = false` to opt out.
        * `dashboards.selected` → the new chart's `selected`.
        * `dashboards.config.grafana.manifest.apiTarget` → the new chart's `grafana.apiTarget`.
        * `dashboards.config.datadog` is removed; it drove nothing.
        * The new chart cannot read the umbrella release's values, so `grafana.instanceSelector` and `grafana.folderUids` must match it. The umbrella chart's install notes print the folder UIDs.
        * Dashboard UIDs are unchanged, so saved links, playlists and alerts keep working.
    * **New dashboard: Loki Meta Monitoring** (`mz-mon-infra-loki`), in the Meta Observability folder. Ingest, queries, object storage, retention, and Loki's own logs.
    * **Fixed: the Loki canary and both memcached exporters were never scraped under `profiles/mtls`.** The subchart's single ServiceMonitor applied one `scheme` to every target, including three that only serve plaintext. They are now collected by a separate monitor, and carry `prometheus.io/service-monitor: "false"` plus `monitoring.materialize.cloud/scrape-scheme: plaintext` on their Services. Installs using mTLS gain `loki_canary_*` and `memcached_*` series that were previously absent.
    * New Terraform inputs: `enable_dashboards`, `dashboards_chart_version`, `dashboards_selected`, `dashboards_instance_selector`, `dashboards_allow_cross_namespace_import`.
* DEP-211 Add infra-net dashboard, and the CNI collection it needs
    * [materialize-monitoring#366](https://github.com/MaterializeInc/materialize-monitoring/pull/366)

### Dependencies

* <details><summary>Included mzmon-lib (shared library) @ v0.13.0..v0.14.0</summary>

    * Split the dashboards chart into one chart per Grafana folder
        * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
        * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
            * The Terraform module installs all three, with no variable changes.
            * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
            * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
            * Dashboard UIDs, titles, and links don't change.
    * Lock file maintenance (pep621)
        * [materialize-monitoring#592](https://github.com/MaterializeInc/materialize-monitoring/pull/592)
    * Update dependency uv_build to >=0.13,<0.14
        * [materialize-monitoring#527](https://github.com/MaterializeInc/materialize-monitoring/pull/527)
        * [`v0.13.1`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0131)
        * [`v0.13.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0130)
    * Update Rust crate jsonschema to 0.59.0
        * [materialize-monitoring#578](https://github.com/MaterializeInc/materialize-monitoring/pull/578)
        * [`v0.59.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0590---2026-10-16)
    * Lock file maintenance (cargo)
        * [materialize-monitoring#567](https://github.com/MaterializeInc/materialize-monitoring/pull/567)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#568](https://github.com/MaterializeInc/materialize-monitoring/pull/568)
    * Pull load balancer and NAT gateway metrics, and fill infra-net's Cloud Networking tab
        * [materialize-monitoring#552](https://github.com/MaterializeInc/materialize-monitoring/pull/552)
        * Six new cloud provider pulls cover the load balancers in front of the cluster and the NAT gateways its traffic leaves through. Each is off until resources are listed.
            * `pipeline.metrics.provider.cloudwatch.nlb.loadBalancers`: Network Load Balancers, each as `arn` with its `targetGroups`, for open and new connections, bytes, resets by sender, and healthy and unhealthy targets. An ARN or its CloudWatch form, such as `net/<name>/<id>`, is accepted; Application Load Balancers are refused.
            * `pipeline.metrics.provider.cloudwatch.natGateway.ids`: NAT gateway IDs, for port allocation errors, dropped packets, idle timeouts, and connections.
            * `pipeline.metrics.provider.gcp.loadBalancing.forwardingRules`: passthrough load balancer forwarding rules, external or internal, for packets and bytes in each direction.
            * `pipeline.metrics.provider.gcp.cloudNat.gateways`: Cloud NAT gateway names, for allocation failures, per-VM port use, open connections, and dropped packets by reason.
            * `pipeline.metrics.provider.azure.loadBalancer.clusters`: AKS cluster names, whose `kubernetes` and `kubernetes-internal` load balancers are pulled for data path availability, backend health probes, bytes, and new connections.
            * `pipeline.metrics.provider.azure.natGateway.names`: NAT gateway names, for data path availability, SNAT connections attempted and failed, and dropped packets.
        * The AWS pulls need only `cloudwatch:GetMetricStatistics`, and the GCP pulls only `roles/monitoring.viewer`, which the existing pulls already use. On Azure, the identity needs Monitoring Reader on the AKS cluster's node resource group and on each NAT gateway.
        * Series from the new pulls carry a `provider_pull` label, `up` included. Series from the existing pulls are unchanged.
        * The new families are tiered by each provider's `metricImportance`, like the existing provider families.
        * Infrastructure Networking's Cloud Networking tab draws the new pulls: target and backend health, connections, resets, traffic, and NAT port exhaustion. Each row renders only where its pull runs, with a note on how to turn on the rest. The two placeholder rows are gone.
    * Update Rust crate rustls to v0.23.46
        * [materialize-monitoring#560](https://github.com/MaterializeInc/materialize-monitoring/pull/560)
    * Update Rust crate tokio to v1.53.3
        * [materialize-monitoring#557](https://github.com/MaterializeInc/materialize-monitoring/pull/557)
        * [`v1.53.3`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.3): Tokio v1.53.3
    * Lead the Loki, Alloy and environment overviews with firing alerts
        * [materialize-monitoring#551](https://github.com/MaterializeInc/materialize-monitoring/pull/551)
        * Loki Meta Monitoring, Alloy Meta Monitoring, and the Summary tab of Materialize Environment Overview now count the alerts firing about their subject, and list every alert firing or pending in an **Alerts** row. Each alert's name links to its entry under Common Alerts.
        * An alert count shows the current value. It reads zero only while the Thanos ruler, and every Loki rule group where a Loki ruler runs, are being evaluated and written back. Otherwise it's empty.
        * The `recommended` metric tier adds `loki_prometheus_rule_group_last_evaluation_timestamp_seconds`, `loki_prometheus_rule_group_interval_seconds`, `loki_ruler_wal_prometheus_remote_storage_highest_timestamp_in_seconds`, and `loki_ruler_wal_prometheus_remote_storage_queue_highest_sent_timestamp_seconds`.
    * Update Rust crate serde-saphyr to v2
        * [materialize-monitoring#553](https://github.com/MaterializeInc/materialize-monitoring/pull/553)
        * [`v2.0.0`](https://redirect.github.com/bourumir-wyngs/serde-saphyr/blob/HEAD/CHANGELOG.md#200-Unreleased)
    * Truncate oversized log lines and add a development alert tier
        * [materialize-monitoring#549](https://github.com/MaterializeInc/materialize-monitoring/pull/549)
        * Oversized log lines are cut rather than dropped, and the cut line ends in a suffix that names the rule: `[TRUNCATED:SAFETYCLAMP]`, `[TRUNCATED:LINE]`, or `[TRUNCATED:FIELDS]`.
            * The agent and the gateway clamp every line to `PIPELINE_LOG_LINE_SAFETY_CLAMP` (default `1MiB`). The gateway then cuts lines to `GATEWAY_LOG_LINE_SIZE_LIMIT` (default `240KiB`), with a fixed `250KiB` backstop. Set either variable in `pipeline.env`, with a unit such as `512KiB`; a bare number stops Alloy from loading its configuration.
            * The gateway cuts label values to `2KiB` and structured metadata to a per-entry budget: `512B` for each key it sets, `16KiB` for `msg` and for keys a Loki push client sends, and `16KiB` held back for a push client's own structured metadata. Entries then fit Loki's default limits rather than being refused, as long as a push client's own structured metadata stays under `16KiB`.
            * A clamped JSON or logfmt line no longer parses, so it reaches Loki without its extracted fields.
        * `loki_process_dropped_lines_total` no longer reports the `too large` reason. Cuts count in `loki_process_truncated_fields_total`, labeled by `field`, which the default metric tier keeps.
        * Alloy Meta Monitoring: the **Truncated Lines** panel counts those cuts by `field`, beside the agents' CRI reassembly cuts.
        * Alerts can carry `audience: development`, for conditions the stack has already contained that the people who write the software can remove. An extra route on `audience="development"` sends them to a development channel, and `rules.overrides` accepts the value.
            * `oversized-log-lines` (`severity: notice`, not in the default set) fires when Alloy cut a log line in the past hour. Select it with `rules.selected`.
    * Terraform: run the postgres-exporter and declare metadata databases
        * [materialize-monitoring#542](https://github.com/MaterializeInc/materialize-monitoring/pull/542)
        * The Terraform module runs the postgres-exporter with `enable_postgres_exporter = true`. It watches Grafana's database whenever the module configures one with a password, plus any database in `postgres_exporter_targets`, with passwords from `postgres_exporter_passwords`. The module creates the exporter's `postgres-exporter` Secret and rolls the exporter when a password changes.
        * The Terraform module takes `metadata_databases` (`flavor` and `resource_id`) for the metadata databases a provider pull watches, and a `metadata_database` flag on an exporter target. Both become `externalDependencies.consensus` entries.
        * `node_selector` and `tolerations` reach the postgres-exporter.
    * Add a postgres_exporter subchart for the metadata and Grafana databases
        * [materialize-monitoring#540](https://github.com/MaterializeInc/materialize-monitoring/pull/540)
        * A `postgres-exporter` subchart (`prometheus-postgres-exporter` 8.2.0, `postgres_exporter` v0.20.1) watches PostgreSQL databases from the inside. It is off by default: enable it with `tags.postgres-exporter: true` and list the databases under `postgres-exporter.targets`. Credentials come from a `postgres-exporter` Secret you create. See the PostgreSQL exporter page for the Secret's shape and the least-privilege `pg_monitor` grant.
        * `externalDependencies.consensus` accepts `flavor: postgres`, with an exporter target's name as `resourceId`. The new `postgres` adapter records `ext:consensus_up`, `ext:consensus_connections_used_ratio`, `ext:consensus_xid_used_ratio`, `ext:consensus_database_bytes` (with a `database` label) and `ext:consensus_version_info` (with a `version` label) for that target.
        * `rules.capabilities` gains a derived capability, `postgres-exporter`, present when the exporter runs.
        * The Materialize Consensus (Metadata) dashboard's Database Internals tab has a PostgreSQL section, rendered where the exporter is scraped, with a Database picker.
    * Add a Thanos meta-monitoring dashboard, with firing alerts on its Overview
        * [materialize-monitoring#525](https://github.com/MaterializeInc/materialize-monitoring/pull/525)
    * Release mzmon-lib (shared library) v0.13.0
        * [materialize-monitoring#484](https://github.com/MaterializeInc/materialize-monitoring/pull/484)
    * Replace serde_yaml_ng with serde-saphyr
        * [materialize-monitoring#529](https://github.com/MaterializeInc/materialize-monitoring/pull/529)
        * Pre-rendered dashboards and the rules `_index.yaml` now use double quotes where a string needs quoting. The parsed content is unchanged, but a byte-level diff of vendored files will show the requoting.
    * Port the Terraform render check to Rust
        * [materialize-monitoring#506](https://github.com/MaterializeInc/materialize-monitoring/pull/506)
    * Add CNPG and Rook Ceph tabs to the Consensus and Persist dashboards
        * [materialize-monitoring#509](https://github.com/MaterializeInc/materialize-monitoring/pull/509)
        * Materialize Consensus has a new Database Internals tab for metadata databases on CloudNativePG, and Materialize Persist a new Object Store Internals tab for persist buckets on Ceph run by Rook. Each appears only when the dependency is scraped — a `PodMonitor` for the CNPG cluster, or Rook's manager and `rook-ceph-exporter` `ServiceMonitor`s — and has a picker, shown only inside that tab's section, for which cluster serves the environment.
    * Lock file maintenance (cargo)
        * [materialize-monitoring#520](https://github.com/MaterializeInc/materialize-monitoring/pull/520)
    * Lock file maintenance (pep621)
        * [materialize-monitoring#521](https://github.com/MaterializeInc/materialize-monitoring/pull/521)
    * Update Rust crate hyper to v1.12.0
        * [materialize-monitoring#507](https://github.com/MaterializeInc/materialize-monitoring/pull/507)
        * [`v1.12.0`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1120-2026-10-06)
    * Update Rust crate jsonschema to v0.58.6
        * [materialize-monitoring#505](https://github.com/MaterializeInc/materialize-monitoring/pull/505)
        * [`v0.58.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0586---2026-10-06)
    * Update Rust crate tokio to v1.53.2
        * [materialize-monitoring#490](https://github.com/MaterializeInc/materialize-monitoring/pull/490)
        * [`v1.53.2`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.2): Tokio v1.53.2
    * Write the chart README badge in release PRs, and collapse dependency rollups
        * [materialize-monitoring#489](https://github.com/MaterializeInc/materialize-monitoring/pull/489)
        * Dependency rollups in `CHANGELOG.md` (`Included <component> @ vPREV..vNEW`) collapse the PRs nested under them in a `<details>`.
    * Update Rust crate jsonschema to v0.58.5
        * [materialize-monitoring#486](https://github.com/MaterializeInc/materialize-monitoring/pull/486)
        * [`v0.58.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0585---2026-10-02)
    * Let alerts read recorded series, and split persist-failures by dependency
        * [materialize-monitoring#483](https://github.com/MaterializeInc/materialize-monitoring/pull/483)
        * Alerts can read the normalized `ext:*` recorded series. Such an alert installs wherever any recording rule producing what it reads installs, and Common Alerts lists what each one reads.
        * **`persist-failures` is split.** Three new alerts join the default set:
            * `consensus-unreachable` (critical) fires when no call to the metadata database has succeeded for five minutes, or a cloud provider reports it down.
            * `consensus-failures` (warning) fires on ten minutes of indeterminate metadata-database failures.
            * `blob-failures` (warning) fires on ten minutes of failed object-storage calls, by operation.
        * `persist-failures` now covers only persist's own failures: compaction, read leases, state updates, columnar validation and statistics. It no longer fires on a failing metadata database or object store, or on `mz_persist_cmd_failed_count`. It remains outside the default set.
        * A metric destination filtering by `minMetricImportance` now receives `ext:consensus_up`, and no longer receives `mz_persist_blob_failures` or `mz_persist_cmd_failed_count`, which no bundled rule reads any more.
    * Release mzmon-lib (shared library) v0.12.0
        * [materialize-monitoring#295](https://github.com/MaterializeInc/materialize-monitoring/pull/295)
    * Record the normalized ext:consensus_* series, with a producer for the registry's rules: branch
        * [materialize-monitoring#475](https://github.com/MaterializeInc/materialize-monitoring/pull/475)
        * New recording rules record the metadata (consensus) database as normalized `ext:consensus_*` series, listed on the new Recorded Series reference page. They install wherever `rules.enabled` is true and their source is present; no selection is needed.
            * `ext:consensus_up` and `ext:consensus_commit_latency_seconds:p99` come from Materialize's own calls, carry `flavor="persist"` and `namespace`, and need no configuration.
            * `ext:consensus_up`, `ext:consensus_storage_used_ratio` and `ext:consensus_xid_used_ratio` from the CloudWatch, Cloud Monitoring and Azure Monitor pulls carry `flavor` (`rds`, `cloudsql`, `azure-postgres`) and `resource`, where the provider publishes each.
        * New value `externalDependencies.consensus`, a list of `{flavor, resourceId}` naming which databases a provider pull watches are a metadata database. The provider-sourced `ext:consensus_*` series record only these, so a pull that also watches Grafana's database no longer needs to be told apart by hand. The render warns when a pull watches databases and none is named.
        * `rules.capabilities` gains three derived capabilities, `cloudwatch`, `cloud-monitoring` and `azure-monitor`, present when the matching `pipeline.metrics.provider.*` pull is enabled.
    * Google Cloud metrics: export over OTLP to the Telemetry API, typed
        * [materialize-monitoring#474](https://github.com/MaterializeInc/materialize-monitoring/pull/474)
        * **Changed:** the Google Cloud metrics destination writes somewhere else. `googleCloudExporter` (Terraform `google_cloud_metrics`) now sends OTLP to Google's Telemetry API instead of using `otelcol.exporter.googlecloud`, and metrics land as `prometheus.googleapis.com/<name>/<kind>` instead of `workload.googleapis.com/mzmon/<name>`. **Cloud Monitoring dashboards, alerting policies and anything else reading the old metric types stop receiving data and have to be repointed.** The old types are not deleted.
            * **Enable the `telemetry.googleapis.com` API on the project before upgrading with this destination on.** Without it every export is refused, and nothing else fails. `roles/monitoring.metricWriter` is still the only role needed.
            * Metrics are billed per sample ingested instead of per byte, about $75 a month at `recommended` on a test install where the old export cost about $2,400.
            * Series carry the `prometheus_target` labels (`project_id`, `location`, `cluster`, `namespace`, `job`, `instance`) and `collected_by="materialize-monitoring"`.
            * Counter values start from zero at the gateway's first scrape, so they differ from Thanos; `rate()` and `increase()` agree.
            * New values `googleCloudExporter.project` and `googleCloudExporter.location` are needed only off GKE.
        * **Changed:** there is no metric prefix any more. `googleCloudExporter.prefix` is removed from the chart values, along with `instrumentation_library_labels`, `skip_create_descriptor` and `service_resource_labels`; setting any of them renders a warning and does nothing.
        * **Deprecated:** Terraform `google_cloud_metrics.prefix` is ignored and warns at plan time; remove it. There is no replacement, because the Telemetry API has no prefix to choose. Everything else in `google_cloud_metrics` is unchanged.
        * **Changed:** the gateway's scrapes honor metric metadata, so every OTLP destination (Google Cloud, Datadog, generic OTLP) receives typed metrics: counters as cumulative sums, histograms as histograms. Metric names in Datadog change accordingly. Thanos and other remote-write destinations are unchanged.
        * `alloy-gateway.alloy.stabilityLevel` now defaults to `experimental`, which the scrapes require; the chart refuses any other level.
        * The agent and gateway now run the Alloy v1.20.0 image their `image.tag` names. Since the bump to `v1.20.0-mz3`, a stale `image.digest` had kept both on Alloy v1.19.2.
        * `denyMetrics` entries match per Prometheus series against typed histograms: denying `foo_bucket` still keeps `foo_count` and `foo_sum`.
    * Update Rust crate hyper-util to v0.1.21
        * [materialize-monitoring#404](https://github.com/MaterializeInc/materialize-monitoring/pull/404)
        * [`v0.1.21`](https://redirect.github.com/hyperium/hyper-util/blob/HEAD/CHANGELOG.md#0121-2026-09-24)
    * Update Rust crate jsonschema to 0.58.0
        * [materialize-monitoring#407](https://github.com/MaterializeInc/materialize-monitoring/pull/407)
        * [`v0.58.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0582---2026-09-28)
        * [`v0.58.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0581---2026-09-26)
        * [`v0.58.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0580---2026-09-25)
    * Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
        * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
        * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.
    * docs: flatten reference/stable-metrics into reference, and reorder by use
        * [materialize-monitoring#442](https://github.com/MaterializeInc/materialize-monitoring/pull/442)
    * dashboards: say object, freshness, and orphaned instead of collection, lag, and leaked
        * [materialize-monitoring#435](https://github.com/MaterializeInc/materialize-monitoring/pull/435)
        * Dashboard panels now use Materialize's product terms: _object_ for collection, _freshness_ for lag, and _orphaned_ for leaked persist data. Several panel titles on `env-top`, `env-upgrade`, `env-persist`, and `env-consensus` changed accordingly; dashboard UIDs and queries did not.
    * dashboards: add Infrastructure Autoscaling and Karpenter
        * [materialize-monitoring#425](https://github.com/MaterializeInc/materialize-monitoring/pull/425)
        * Two new dashboards, installed by the default `infra-*` pattern: **Infrastructure Autoscaling** (`infra-autoscaling`), on every cloud, and **Karpenter** (`infra-karpenter`), which has data on EKS where Karpenter's ServiceMonitor is applied.
        * kube-state-metrics now publishes `kube_node_labels` for each provisioner's pool label, the instance type and the zone, set by the new default `kube-state-metrics.metricLabelsAllowlist`. An install that brings its own kube-state-metrics needs the same allowlist for the Node Pools tab.
    * Update Rust crate promql-parser to 0.11.0
        * [materialize-monitoring#428](https://github.com/MaterializeInc/materialize-monitoring/pull/428)
        * [`v0.11.0`](https://redirect.github.com/GreptimeTeam/promql-parser/releases/tag/v0.11.0)
    * Render LogQL alerts from the query registry and deliver them to the Loki ruler
        * [materialize-monitoring#426](https://github.com/MaterializeInc/materialize-monitoring/pull/426)
        * Bundled log-derived alerts, evaluated by the Loki ruler. `materialize-panic`, `data-correctness-error` and `persist-filter-pushdown-violation` are in the default set. `trace-logging-enabled` installs when selected.
        * Every bundled `PrometheusRule` now carries `mzmon.materialize.cloud/flavor: promql` or `logql`. The alloy-gateway writes `logql` ones into the Loki ruler through its API, including a deployment's own. They install only where the ruler's rule store accepts writes; a `local` store, which a filesystem-only Loki gets, leaves them out with a render warning.
        * `thanos.ruler.autoImportPrometheusRules.labelSelector` defaults to `mzmon.materialize.cloud/flavor!: logql`. A replacement selector has to keep that key, or select `flavor: promql`. A cluster running a Prometheus Operator admission webhook has to exclude `flavor: logql` from it.
        * New `rules.logTenants`: the Loki tenants the log-derived rules are written into. Empty means `pipeline.logging.tenancy.staticTenant`. List them under `byEnvironment` tenancy.
        * The generated rule index moved from `pre-rendered/rules/prometheus/_index.yaml` to `pre-rendered/rules/_index.yaml`, and records each rule's `engine`.
    * chore(deps): update rust crate tokio-rustls to v0.26.6
        * [materialize-monitoring#427](https://github.com/MaterializeInc/materialize-monitoring/pull/427)
    * DEP-233 Pull instance availability from each cloud's monitoring API
        * [materialize-monitoring#422](https://github.com/MaterializeInc/materialize-monitoring/pull/422)
        * Pull what each cloud publishes about instance availability, off by default:
            * `pipeline.metrics.provider.cloudwatch.eks.clusters` pulls EC2 status checks for every node of the listed EKS clusters, their managed node groups' sizes, and the region's On-Demand vCPU usage. It needs `cloudwatch:GetMetricData`, `cloudwatch:ListMetrics`, `tag:GetResources` and `autoscaling:DescribeAutoScalingGroups`.
            * `pipeline.metrics.provider.gcp.compute.regions` pulls per-family CPU and local-SSD quota, usage against limit, and refusals. `roles/monitoring.viewer` already covers it.
            * `pipeline.metrics.provider.azure.aks.clusters` pulls the AKS cluster autoscaler's gauges and each node VM's availability. It needs Monitoring Reader on each cluster and its node resource group.
            * The new families (`aws_ec2_*`, `aws_autoscaling_*`, `aws_usage_*`, `stackdriver_compute_googleapis_com_location_*`, `azure_microsoft_containerservice_managedclusters_*` and `azure_microsoft_compute_virtualmachinescalesets_*`) take each provider's `metricImportance`.
    * dashboards: add Persist, Consensus and Cloud Provider dashboards
        * [materialize-monitoring#419](https://github.com/MaterializeInc/materialize-monitoring/pull/419)
        * Three new dashboards, installed by default: **Materialize Persist (Storage)** (`env-persist`) and **Materialize Consensus (Metadata)** (`env-consensus`), Materialize's own view of object storage and the metadata database, and **Infrastructure Cloud Provider** (`infra-cloud`), which draws the metrics collected by `pipeline.metrics.provider`.
        * **Infrastructure Networking** (`infra-net`) now shows its CNI and Security vendor rows. They were hidden on every cluster, which read as "No Dataplane Metrics".
        * About 50 persist and timestamp-oracle metric families now ship to destinations at `minMetricImportance: recommended`, and the cloud provider families named by `infra-cloud` join the `diagnostic` tier. `pipeline.metrics.provider.*.metricImportance` still decides every tier above `diagnostic`.
    * DEP-301 Pull Azure Monitor metrics into the gateway
        * [materialize-monitoring#417](https://github.com/MaterializeInc/materialize-monitoring/pull/417)
        * **New `pipeline.metrics.provider.azure`**, off by default.
            * It pulls a fixed, minimal set of PostgreSQL Flexible Server and Blob Storage metrics from Azure Monitor, for the servers and storage accounts listed under it. Nothing is discovered.
            * Join on `resourceName`. `instance` is `postgres`, `blob_capacity` or `blob_requests`.
            * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
        * **Credentials come from the gateway pod's identity, never from values.** The identity needs Monitoring Reader on each named resource.
            * Workload identity needs both the `azure.workload.identity/client-id` annotation on `alloy-gateway.serviceAccount` and the `azure.workload.identity/use: "true"` label in `alloy-gateway.controller.podLabels`.
            * The Terraform module sets the label whenever the annotation is present.
        * **Azure families default to the `extended` tier**, like the other providers.
    * Alert on freshness, hydration and replica health, split by who acts on it
        * [materialize-monitoring#418](https://github.com/MaterializeInc/materialize-monitoring/pull/418)
        * The default set gains ten alerting rules: `environmentd-down`, `environmentd-not-scraped`, `system-cluster-falling-behind`, `system-cluster-stale`, `system-cluster-hydration-stuck`, `system-cluster-memory-near-limit`, `cluster-replica-not-ready`, `cluster-hydration-stuck`, `cluster-memory-near-limit` and `cluster-replica-oomkilled`.
            * `cluster-falling-behind`, `cluster-stale`, `cluster-memory-high`, `cluster-cpu-high` and `source-disconnected` are new and install only when selected.
            * The user-cluster rules install as a third `PrometheusRule`, `<release>-materialize-workload-alerts`.
        * Every bundled alert carries an `audience` label, `platform` or `workload`, for routing with `alerting.routes.extra`. Alerts about a cluster also carry `cluster_name`.
        * `rules.overrides.<alert>` is new: it sets a rule's `for` and adds or replaces its labels. A deployment whose clusters take longer than an hour to hydrate should lengthen `cluster-hydration-stuck`'s `for`.
    * Adopt the registry's parameters in the alerts, fix what that exposed, and generate the rules
        * [materialize-monitoring#413](https://github.com/MaterializeInc/materialize-monitoring/pull/413)
    * Add an alerting render context, capabilities and gen-rules to the query registry
        * [materialize-monitoring#412](https://github.com/MaterializeInc/materialize-monitoring/pull/412)
    * Add an Alloy meta-monitoring dashboard, and fix infra-loki's level picker
        * [materialize-monitoring#397](https://github.com/MaterializeInc/materialize-monitoring/pull/397)
        * **New dashboard: Alloy Meta Monitoring** (`mz-mon-infra-alloy`), in the Meta Observability folder. Collector health, both pipelines hop by hop, ingest over log push, remote write and OTLP, component and configuration state with uptime, gateway clustering, resource limits including `GOMEMLIMIT`, Kubernetes events including the pre-install validation Jobs, and Alloy's own logs.
        * Fixed the Level picker on Loki Meta Monitoring, which offered only "All".
        * Metric tiers now include the Alloy families the new dashboard reads. `loki_source_file_read_bytes_total` leaves the tiers, and the generic Go runtime families it adds are `extended`, so a metered destination on the default tier does not receive every target's copy.
    * DEP-301 Pull CloudWatch and Cloud Monitoring metrics into the gateway
        * [materialize-monitoring#396](https://github.com/MaterializeInc/materialize-monitoring/pull/396)
        * **New `pipeline.metrics.provider.cloudwatch` and `pipeline.metrics.provider.gcp`**, both off by default.
            * They pull a fixed, minimal set of RDS and S3 metrics from CloudWatch, and of Cloud SQL and GCS metrics from Cloud Monitoring, for the resources listed under each. Nothing is discovered.
            * On CloudWatch series `instance` is the resource; join on `dimension_DBInstanceIdentifier` or `dimension_BucketName`.
            * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
        * **Credentials come from the gateway pod's identity, never from values.**
            * CloudWatch needs `cloudwatch:GetMetricStatistics`, and `iam:ListAccountAliases` for the `account_alias` label, through IRSA, EKS Pod Identity, or static keys in the `mzmon-alloy-gateway-env` Secret.
            * GCP needs `roles/monitoring.viewer` through Workload Identity.
        * **Outside Google Cloud, a GCP pull needs `GOOGLE_APPLICATION_CREDENTIALS`.** With no credential at all, the exporter cannot start and the gateway fails to load.
        * **Provider families default to the `extended` tier.** They reach the bundled Thanos, and not a destination that filters at `recommended` or `essential`, unless `metricImportance` is raised.
        * **Provider data is minutes old.** Query it with `last_over_time(...[15m])` or wider. Each gateway restart leaves a gap in Cloud Monitoring series as long as that lag.
    * Update Rust crate thiserror to v2.0.21
        * [materialize-monitoring#399](https://github.com/MaterializeInc/materialize-monitoring/pull/399)
        * [`v2.0.21`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.21)
    * Update Rust crate jsonschema to 0.57.0
        * [materialize-monitoring#390](https://github.com/MaterializeInc/materialize-monitoring/pull/390)
        * [`v0.57.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0570---2026-09-22)
    * Fall back to CLUSTER_NAME for the gateway's log cluster label
        * [materialize-monitoring#385](https://github.com/MaterializeInc/materialize-monitoring/pull/385)
    * Reassemble and classify Rust panics, and parse tracing's plain text format
        * [materialize-monitoring#376](https://github.com/MaterializeInc/materialize-monitoring/pull/376)
        * Rust panics from Materialize services now arrive as a **single log entry** rather than one entry per line of the backtrace, carrying `level=CRITICAL` and `panic_thread` / `panic_location` as structured metadata. The `msg` names the source location and the panic message.
        * `balancerd` and `materialize-operator` logs now carry a parsed `level` and `target`. Both previously landed as `level="UNKNOWN"` for every line.
        * **React to this if you filter or size on log level.** Those services' `WARN` and `ERROR` lines are no longer swept into the `UNKNOWN` rate-limit bucket, which drops, so they now reach Loki reliably and ingested volume from the operator namespace rises. A saved query or alert matching `level="UNKNOWN"` on these services will stop matching.
    * Update Rust crate clap to v4.6.7
        * [materialize-monitoring#355](https://github.com/MaterializeInc/materialize-monitoring/pull/355)
        * [`v4.6.7`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.6...clap_complete-v4.6.7)
    * Update Rust crate rustls to v0.23.45
        * [materialize-monitoring#349](https://github.com/MaterializeInc/materialize-monitoring/pull/349)
    * Update Rust crate jsonschema to 0.56.0
        * [materialize-monitoring#267](https://github.com/MaterializeInc/materialize-monitoring/pull/267)
        * [`v0.56.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0560---2026-09-10)
        * [`v0.55.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0551---2026-09-08)
        * [`v0.55.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0550---2026-09-06)
        * [`v0.54.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0540---2026-09-06)
        * [`v0.53.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0530---2026-09-02)
        * [`v0.52.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0521---2026-08-30)
        * [`v0.52.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0520---2026-08-26)
        * [`v0.51.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0510---2026-08-23)
        * [`v0.50.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0501---2026-08-22)
        * [`v0.50.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0500---2026-08-20)
    * Update Rust crate reqwest to v0.13.5
        * [materialize-monitoring#335](https://github.com/MaterializeInc/materialize-monitoring/pull/335)
        * [`v0.13.5`](https://redirect.github.com/seanmonstar/reqwest/blob/HEAD/CHANGELOG.md#v0135)
    * Update Rust crate rustls to v0.23.44
        * [materialize-monitoring#332](https://github.com/MaterializeInc/materialize-monitoring/pull/332)
    * Update Rust crate tokio-rustls to v0.26.5
        * [materialize-monitoring#326](https://github.com/MaterializeInc/materialize-monitoring/pull/326)
    * Add some sample prose in heather's voice
        * [materialize-monitoring#331](https://github.com/MaterializeInc/materialize-monitoring/pull/331)
    * Add Dashboard Folders; Update tags
        * [materialize-monitoring#329](https://github.com/MaterializeInc/materialize-monitoring/pull/329)
        * Added several GrafanaFolder resources (default enabled: mzmon-infra, mzmon-materialize, mzmon-meta-o11y)
        * Changed monitoring tag to mzmon within dashboards
    * Update Rust crate indexmap to v2.14.2
        * [materialize-monitoring#328](https://github.com/MaterializeInc/materialize-monitoring/pull/328)
        * [`v2.14.2`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2142-2026-09-04)
    * Show total lag in env-top / env-upgrade
        * [materialize-monitoring#312](https://github.com/MaterializeInc/materialize-monitoring/pull/312)
        * Add new queries around max lag (materialize.compute.freshness.lag_total_by_cluster, materialize.generations.lag.total)
        * Show max lag as new panels (including per-cluster breakdown) in env-top and env-upgrade dashboards
    * DEP-242 Add infra-nodes dashboard
        * [materialize-monitoring#311](https://github.com/MaterializeInc/materialize-monitoring/pull/311)
        * Adds an infra-nodes dashboard that is installed by default
    * Update Rust crate indexmap to v2.14.1
        * [materialize-monitoring#309](https://github.com/MaterializeInc/materialize-monitoring/pull/309)
        * [`v2.14.1`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2141-2026-08-28)
    * DEP-209 Add Infrastructure Logs & Events Dashboard
        * [materialize-monitoring#307](https://github.com/MaterializeInc/materialize-monitoring/pull/307)
        * Adds new infra-logs dashboard that is enabled by default
    * Update Rust crate hyper to v1.11.1
        * [materialize-monitoring#302](https://github.com/MaterializeInc/materialize-monitoring/pull/302)
        * [`v1.11.1`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1111-2026-08-27)

  </details>

## mzmon-lib (shared library) v0.12.0

* Record the normalized ext:consensus_* series, with a producer for the registry's rules: branch
    * [materialize-monitoring#475](https://github.com/MaterializeInc/materialize-monitoring/pull/475)
    * New recording rules record the metadata (consensus) database as normalized `ext:consensus_*` series, listed on the new Recorded Series reference page. They install wherever `rules.enabled` is true and their source is present; no selection is needed.
        * `ext:consensus_up` and `ext:consensus_commit_latency_seconds:p99` come from Materialize's own calls, carry `flavor="persist"` and `namespace`, and need no configuration.
        * `ext:consensus_up`, `ext:consensus_storage_used_ratio` and `ext:consensus_xid_used_ratio` from the CloudWatch, Cloud Monitoring and Azure Monitor pulls carry `flavor` (`rds`, `cloudsql`, `azure-postgres`) and `resource`, where the provider publishes each.
    * New value `externalDependencies.consensus`, a list of `{flavor, resourceId}` naming which databases a provider pull watches are a metadata database. The provider-sourced `ext:consensus_*` series record only these, so a pull that also watches Grafana's database no longer needs to be told apart by hand. The render warns when a pull watches databases and none is named.
    * `rules.capabilities` gains three derived capabilities, `cloudwatch`, `cloud-monitoring` and `azure-monitor`, present when the matching `pipeline.metrics.provider.*` pull is enabled.
* Google Cloud metrics: export over OTLP to the Telemetry API, typed
    * [materialize-monitoring#474](https://github.com/MaterializeInc/materialize-monitoring/pull/474)
    * **Changed:** the Google Cloud metrics destination writes somewhere else. `googleCloudExporter` (Terraform `google_cloud_metrics`) now sends OTLP to Google's Telemetry API instead of using `otelcol.exporter.googlecloud`, and metrics land as `prometheus.googleapis.com/<name>/<kind>` instead of `workload.googleapis.com/mzmon/<name>`. **Cloud Monitoring dashboards, alerting policies and anything else reading the old metric types stop receiving data and have to be repointed.** The old types are not deleted.
        * **Enable the `telemetry.googleapis.com` API on the project before upgrading with this destination on.** Without it every export is refused, and nothing else fails. `roles/monitoring.metricWriter` is still the only role needed.
        * Metrics are billed per sample ingested instead of per byte, about $75 a month at `recommended` on a test install where the old export cost about $2,400.
        * Series carry the `prometheus_target` labels (`project_id`, `location`, `cluster`, `namespace`, `job`, `instance`) and `collected_by="materialize-monitoring"`.
        * Counter values start from zero at the gateway's first scrape, so they differ from Thanos; `rate()` and `increase()` agree.
        * New values `googleCloudExporter.project` and `googleCloudExporter.location` are needed only off GKE.
    * **Changed:** there is no metric prefix any more. `googleCloudExporter.prefix` is removed from the chart values, along with `instrumentation_library_labels`, `skip_create_descriptor` and `service_resource_labels`; setting any of them renders a warning and does nothing.
    * **Deprecated:** Terraform `google_cloud_metrics.prefix` is ignored and warns at plan time; remove it. There is no replacement, because the Telemetry API has no prefix to choose. Everything else in `google_cloud_metrics` is unchanged.
    * **Changed:** the gateway's scrapes honor metric metadata, so every OTLP destination (Google Cloud, Datadog, generic OTLP) receives typed metrics: counters as cumulative sums, histograms as histograms. Metric names in Datadog change accordingly. Thanos and other remote-write destinations are unchanged.
    * `alloy-gateway.alloy.stabilityLevel` now defaults to `experimental`, which the scrapes require; the chart refuses any other level.
    * The agent and gateway now run the Alloy v1.20.0 image their `image.tag` names. Since the bump to `v1.20.0-mz3`, a stale `image.digest` had kept both on Alloy v1.19.2.
    * `denyMetrics` entries match per Prometheus series against typed histograms: denying `foo_bucket` still keeps `foo_count` and `foo_sum`.
* Update Rust crate hyper-util to v0.1.21
    * [materialize-monitoring#404](https://github.com/MaterializeInc/materialize-monitoring/pull/404)
    * [`v0.1.21`](https://redirect.github.com/hyperium/hyper-util/blob/HEAD/CHANGELOG.md#0121-2026-09-24)
* Update Rust crate jsonschema to 0.58.0
    * [materialize-monitoring#407](https://github.com/MaterializeInc/materialize-monitoring/pull/407)
    * [`v0.58.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0582---2026-09-28)
    * [`v0.58.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0581---2026-09-26)
    * [`v0.58.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0580---2026-09-25)
* Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
    * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
    * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.
* docs: flatten reference/stable-metrics into reference, and reorder by use
    * [materialize-monitoring#442](https://github.com/MaterializeInc/materialize-monitoring/pull/442)
* dashboards: say object, freshness, and orphaned instead of collection, lag, and leaked
    * [materialize-monitoring#435](https://github.com/MaterializeInc/materialize-monitoring/pull/435)
    * Dashboard panels now use Materialize's product terms: _object_ for collection, _freshness_ for lag, and _orphaned_ for leaked persist data. Several panel titles on `env-top`, `env-upgrade`, `env-persist`, and `env-consensus` changed accordingly; dashboard UIDs and queries did not.
* dashboards: add Infrastructure Autoscaling and Karpenter
    * [materialize-monitoring#425](https://github.com/MaterializeInc/materialize-monitoring/pull/425)
    * Two new dashboards, installed by the default `infra-*` pattern: **Infrastructure Autoscaling** (`infra-autoscaling`), on every cloud, and **Karpenter** (`infra-karpenter`), which has data on EKS where Karpenter's ServiceMonitor is applied.
    * kube-state-metrics now publishes `kube_node_labels` for each provisioner's pool label, the instance type and the zone, set by the new default `kube-state-metrics.metricLabelsAllowlist`. An install that brings its own kube-state-metrics needs the same allowlist for the Node Pools tab.
* Update Rust crate promql-parser to 0.11.0
    * [materialize-monitoring#428](https://github.com/MaterializeInc/materialize-monitoring/pull/428)
    * [`v0.11.0`](https://redirect.github.com/GreptimeTeam/promql-parser/releases/tag/v0.11.0)
* Render LogQL alerts from the query registry and deliver them to the Loki ruler
    * [materialize-monitoring#426](https://github.com/MaterializeInc/materialize-monitoring/pull/426)
    * Bundled log-derived alerts, evaluated by the Loki ruler. `materialize-panic`, `data-correctness-error` and `persist-filter-pushdown-violation` are in the default set. `trace-logging-enabled` installs when selected.
    * Every bundled `PrometheusRule` now carries `mzmon.materialize.cloud/flavor: promql` or `logql`. The alloy-gateway writes `logql` ones into the Loki ruler through its API, including a deployment's own. They install only where the ruler's rule store accepts writes; a `local` store, which a filesystem-only Loki gets, leaves them out with a render warning.
    * `thanos.ruler.autoImportPrometheusRules.labelSelector` defaults to `mzmon.materialize.cloud/flavor!: logql`. A replacement selector has to keep that key, or select `flavor: promql`. A cluster running a Prometheus Operator admission webhook has to exclude `flavor: logql` from it.
    * New `rules.logTenants`: the Loki tenants the log-derived rules are written into. Empty means `pipeline.logging.tenancy.staticTenant`. List them under `byEnvironment` tenancy.
    * The generated rule index moved from `pre-rendered/rules/prometheus/_index.yaml` to `pre-rendered/rules/_index.yaml`, and records each rule's `engine`.
* chore(deps): update rust crate tokio-rustls to v0.26.6
    * [materialize-monitoring#427](https://github.com/MaterializeInc/materialize-monitoring/pull/427)
* DEP-233 Pull instance availability from each cloud's monitoring API
    * [materialize-monitoring#422](https://github.com/MaterializeInc/materialize-monitoring/pull/422)
    * Pull what each cloud publishes about instance availability, off by default:
        * `pipeline.metrics.provider.cloudwatch.eks.clusters` pulls EC2 status checks for every node of the listed EKS clusters, their managed node groups' sizes, and the region's On-Demand vCPU usage. It needs `cloudwatch:GetMetricData`, `cloudwatch:ListMetrics`, `tag:GetResources` and `autoscaling:DescribeAutoScalingGroups`.
        * `pipeline.metrics.provider.gcp.compute.regions` pulls per-family CPU and local-SSD quota, usage against limit, and refusals. `roles/monitoring.viewer` already covers it.
        * `pipeline.metrics.provider.azure.aks.clusters` pulls the AKS cluster autoscaler's gauges and each node VM's availability. It needs Monitoring Reader on each cluster and its node resource group.
        * The new families (`aws_ec2_*`, `aws_autoscaling_*`, `aws_usage_*`, `stackdriver_compute_googleapis_com_location_*`, `azure_microsoft_containerservice_managedclusters_*` and `azure_microsoft_compute_virtualmachinescalesets_*`) take each provider's `metricImportance`.
* dashboards: add Persist, Consensus and Cloud Provider dashboards
    * [materialize-monitoring#419](https://github.com/MaterializeInc/materialize-monitoring/pull/419)
    * Three new dashboards, installed by default: **Materialize Persist (Storage)** (`env-persist`) and **Materialize Consensus (Metadata)** (`env-consensus`), Materialize's own view of object storage and the metadata database, and **Infrastructure Cloud Provider** (`infra-cloud`), which draws the metrics collected by `pipeline.metrics.provider`.
    * **Infrastructure Networking** (`infra-net`) now shows its CNI and Security vendor rows. They were hidden on every cluster, which read as "No Dataplane Metrics".
    * About 50 persist and timestamp-oracle metric families now ship to destinations at `minMetricImportance: recommended`, and the cloud provider families named by `infra-cloud` join the `diagnostic` tier. `pipeline.metrics.provider.*.metricImportance` still decides every tier above `diagnostic`.
* DEP-301 Pull Azure Monitor metrics into the gateway
    * [materialize-monitoring#417](https://github.com/MaterializeInc/materialize-monitoring/pull/417)
    * **New `pipeline.metrics.provider.azure`**, off by default.
        * It pulls a fixed, minimal set of PostgreSQL Flexible Server and Blob Storage metrics from Azure Monitor, for the servers and storage accounts listed under it. Nothing is discovered.
        * Join on `resourceName`. `instance` is `postgres`, `blob_capacity` or `blob_requests`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.** The identity needs Monitoring Reader on each named resource.
        * Workload identity needs both the `azure.workload.identity/client-id` annotation on `alloy-gateway.serviceAccount` and the `azure.workload.identity/use: "true"` label in `alloy-gateway.controller.podLabels`.
        * The Terraform module sets the label whenever the annotation is present.
    * **Azure families default to the `extended` tier**, like the other providers.
* Alert on freshness, hydration and replica health, split by who acts on it
    * [materialize-monitoring#418](https://github.com/MaterializeInc/materialize-monitoring/pull/418)
    * The default set gains ten alerting rules: `environmentd-down`, `environmentd-not-scraped`, `system-cluster-falling-behind`, `system-cluster-stale`, `system-cluster-hydration-stuck`, `system-cluster-memory-near-limit`, `cluster-replica-not-ready`, `cluster-hydration-stuck`, `cluster-memory-near-limit` and `cluster-replica-oomkilled`.
        * `cluster-falling-behind`, `cluster-stale`, `cluster-memory-high`, `cluster-cpu-high` and `source-disconnected` are new and install only when selected.
        * The user-cluster rules install as a third `PrometheusRule`, `<release>-materialize-workload-alerts`.
    * Every bundled alert carries an `audience` label, `platform` or `workload`, for routing with `alerting.routes.extra`. Alerts about a cluster also carry `cluster_name`.
    * `rules.overrides.<alert>` is new: it sets a rule's `for` and adds or replaces its labels. A deployment whose clusters take longer than an hour to hydrate should lengthen `cluster-hydration-stuck`'s `for`.
* Adopt the registry's parameters in the alerts, fix what that exposed, and generate the rules
    * [materialize-monitoring#413](https://github.com/MaterializeInc/materialize-monitoring/pull/413)
* Add an alerting render context, capabilities and gen-rules to the query registry
    * [materialize-monitoring#412](https://github.com/MaterializeInc/materialize-monitoring/pull/412)
* Add an Alloy meta-monitoring dashboard, and fix infra-loki's level picker
    * [materialize-monitoring#397](https://github.com/MaterializeInc/materialize-monitoring/pull/397)
    * **New dashboard: Alloy Meta Monitoring** (`mz-mon-infra-alloy`), in the Meta Observability folder. Collector health, both pipelines hop by hop, ingest over log push, remote write and OTLP, component and configuration state with uptime, gateway clustering, resource limits including `GOMEMLIMIT`, Kubernetes events including the pre-install validation Jobs, and Alloy's own logs.
    * Fixed the Level picker on Loki Meta Monitoring, which offered only "All".
    * Metric tiers now include the Alloy families the new dashboard reads. `loki_source_file_read_bytes_total` leaves the tiers, and the generic Go runtime families it adds are `extended`, so a metered destination on the default tier does not receive every target's copy.
* DEP-301 Pull CloudWatch and Cloud Monitoring metrics into the gateway
    * [materialize-monitoring#396](https://github.com/MaterializeInc/materialize-monitoring/pull/396)
    * **New `pipeline.metrics.provider.cloudwatch` and `pipeline.metrics.provider.gcp`**, both off by default.
        * They pull a fixed, minimal set of RDS and S3 metrics from CloudWatch, and of Cloud SQL and GCS metrics from Cloud Monitoring, for the resources listed under each. Nothing is discovered.
        * On CloudWatch series `instance` is the resource; join on `dimension_DBInstanceIdentifier` or `dimension_BucketName`.
        * See [Cloud Provider Metrics](https://materializeinc.github.io/materialize-monitoring/metrics/collecting/cloud-provider-metrics/).
    * **Credentials come from the gateway pod's identity, never from values.**
        * CloudWatch needs `cloudwatch:GetMetricStatistics`, and `iam:ListAccountAliases` for the `account_alias` label, through IRSA, EKS Pod Identity, or static keys in the `mzmon-alloy-gateway-env` Secret.
        * GCP needs `roles/monitoring.viewer` through Workload Identity.
    * **Outside Google Cloud, a GCP pull needs `GOOGLE_APPLICATION_CREDENTIALS`.** With no credential at all, the exporter cannot start and the gateway fails to load.
    * **Provider families default to the `extended` tier.** They reach the bundled Thanos, and not a destination that filters at `recommended` or `essential`, unless `metricImportance` is raised.
    * **Provider data is minutes old.** Query it with `last_over_time(...[15m])` or wider. Each gateway restart leaves a gap in Cloud Monitoring series as long as that lag.
* Update Rust crate thiserror to v2.0.21
    * [materialize-monitoring#399](https://github.com/MaterializeInc/materialize-monitoring/pull/399)
    * [`v2.0.21`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.21)
* Update Rust crate jsonschema to 0.57.0
    * [materialize-monitoring#390](https://github.com/MaterializeInc/materialize-monitoring/pull/390)
    * [`v0.57.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0570---2026-09-22)
* Fall back to CLUSTER_NAME for the gateway's log cluster label
    * [materialize-monitoring#385](https://github.com/MaterializeInc/materialize-monitoring/pull/385)
* Add a Loki meta-monitoring dashboard, and split dashboards into their own chart
    * [materialize-monitoring#383](https://github.com/MaterializeInc/materialize-monitoring/pull/383)
    * **Dashboards now install from a separate chart.** `materialize-monitoring-dashboards` is a release of its own, installed beside `materialize-monitoring` in the same namespace. The umbrella chart no longer creates dashboards; a release that upgrades without installing the new chart will have its dashboards removed. Helm stores a release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set outgrew.
        * Terraform installs it automatically — set `enable_dashboards = false` to opt out.
        * `dashboards.selected` → the new chart's `selected`.
        * `dashboards.config.grafana.manifest.apiTarget` → the new chart's `grafana.apiTarget`.
        * `dashboards.config.datadog` is removed; it drove nothing.
        * The new chart cannot read the umbrella release's values, so `grafana.instanceSelector` and `grafana.folderUids` must match it. The umbrella chart's install notes print the folder UIDs.
        * Dashboard UIDs are unchanged, so saved links, playlists and alerts keep working.
    * **New dashboard: Loki Meta Monitoring** (`mz-mon-infra-loki`), in the Meta Observability folder. Ingest, queries, object storage, retention, and Loki's own logs.
    * **Fixed: the Loki canary and both memcached exporters were never scraped under `profiles/mtls`.** The subchart's single ServiceMonitor applied one `scheme` to every target, including three that only serve plaintext. They are now collected by a separate monitor, and carry `prometheus.io/service-monitor: "false"` plus `monitoring.materialize.cloud/scrape-scheme: plaintext` on their Services. Installs using mTLS gain `loki_canary_*` and `memcached_*` series that were previously absent.
    * New Terraform inputs: `enable_dashboards`, `dashboards_chart_version`, `dashboards_selected`, `dashboards_instance_selector`, `dashboards_allow_cross_namespace_import`.
* Reassemble and classify Rust panics, and parse tracing's plain text format
    * [materialize-monitoring#376](https://github.com/MaterializeInc/materialize-monitoring/pull/376)
    * Rust panics from Materialize services now arrive as a **single log entry** rather than one entry per line of the backtrace, carrying `level=CRITICAL` and `panic_thread` / `panic_location` as structured metadata. The `msg` names the source location and the panic message.
    * `balancerd` and `materialize-operator` logs now carry a parsed `level` and `target`. Both previously landed as `level="UNKNOWN"` for every line.
    * **React to this if you filter or size on log level.** Those services' `WARN` and `ERROR` lines are no longer swept into the `UNKNOWN` rate-limit bucket, which drops, so they now reach Loki reliably and ingested volume from the operator namespace rises. A saved query or alert matching `level="UNKNOWN"` on these services will stop matching.
* DEP-211 Add infra-net dashboard, and the CNI collection it needs
    * [materialize-monitoring#366](https://github.com/MaterializeInc/materialize-monitoring/pull/366)
* Update Rust crate clap to v4.6.7
    * [materialize-monitoring#355](https://github.com/MaterializeInc/materialize-monitoring/pull/355)
    * [`v4.6.7`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.6...clap_complete-v4.6.7)
* Update Rust crate rustls to v0.23.45
    * [materialize-monitoring#349](https://github.com/MaterializeInc/materialize-monitoring/pull/349)
* Update Rust crate jsonschema to 0.56.0
    * [materialize-monitoring#267](https://github.com/MaterializeInc/materialize-monitoring/pull/267)
    * [`v0.56.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0560---2026-09-10)
    * [`v0.55.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0551---2026-09-08)
    * [`v0.55.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0550---2026-09-06)
    * [`v0.54.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0540---2026-09-06)
    * [`v0.53.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0530---2026-09-02)
    * [`v0.52.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0521---2026-08-30)
    * [`v0.52.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0520---2026-08-26)
    * [`v0.51.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0510---2026-08-23)
    * [`v0.50.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0501---2026-08-22)
    * [`v0.50.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0500---2026-08-20)
* Update Rust crate reqwest to v0.13.5
    * [materialize-monitoring#335](https://github.com/MaterializeInc/materialize-monitoring/pull/335)
    * [`v0.13.5`](https://redirect.github.com/seanmonstar/reqwest/blob/HEAD/CHANGELOG.md#v0135)
* Update Rust crate rustls to v0.23.44
    * [materialize-monitoring#332](https://github.com/MaterializeInc/materialize-monitoring/pull/332)
* Update Rust crate tokio-rustls to v0.26.5
    * [materialize-monitoring#326](https://github.com/MaterializeInc/materialize-monitoring/pull/326)
* Add some sample prose in heather's voice
    * [materialize-monitoring#331](https://github.com/MaterializeInc/materialize-monitoring/pull/331)
* Add Dashboard Folders; Update tags
    * [materialize-monitoring#329](https://github.com/MaterializeInc/materialize-monitoring/pull/329)
    * Added several GrafanaFolder resources (default enabled: mzmon-infra, mzmon-materialize, mzmon-meta-o11y)
    * Changed monitoring tag to mzmon within dashboards
* Update Rust crate indexmap to v2.14.2
    * [materialize-monitoring#328](https://github.com/MaterializeInc/materialize-monitoring/pull/328)
    * [`v2.14.2`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2142-2026-09-04)
* Show total lag in env-top / env-upgrade
    * [materialize-monitoring#312](https://github.com/MaterializeInc/materialize-monitoring/pull/312)
    * Add new queries around max lag (materialize.compute.freshness.lag_total_by_cluster, materialize.generations.lag.total)
    * Show max lag as new panels (including per-cluster breakdown) in env-top and env-upgrade dashboards
* DEP-242 Add infra-nodes dashboard
    * [materialize-monitoring#311](https://github.com/MaterializeInc/materialize-monitoring/pull/311)
    * Adds an infra-nodes dashboard that is installed by default
* Update Rust crate indexmap to v2.14.1
    * [materialize-monitoring#309](https://github.com/MaterializeInc/materialize-monitoring/pull/309)
    * [`v2.14.1`](https://redirect.github.com/indexmap-rs/indexmap/blob/HEAD/RELEASES.md#2141-2026-08-28)
* DEP-209 Add Infrastructure Logs & Events Dashboard
    * [materialize-monitoring#307](https://github.com/MaterializeInc/materialize-monitoring/pull/307)
    * Adds new infra-logs dashboard that is enabled by default
* Update Rust crate hyper to v1.11.1
    * [materialize-monitoring#302](https://github.com/MaterializeInc/materialize-monitoring/pull/302)
    * [`v1.11.1`](https://redirect.github.com/hyperium/hyper/blob/HEAD/CHANGELOG.md#v1111-2026-08-27)
* DEP-240 Ensure kube-state-metrics metrics do not have namespace overwritten
    * [materialize-monitoring#297](https://github.com/MaterializeInc/materialize-monitoring/pull/297)
    * regression: kube-state-metrics were namespaced as `export_namespace=$target` with `namespace=monitoring` on all because the scraper overwrote that label with the namespace KSM was running in
* DEP-209 Create a dashboard for Materialize logs and events
    * [materialize-monitoring#296](https://github.com/MaterializeInc/materialize-monitoring/pull/296)
    * Adds the new mz-mon-env-logs dashboard, installed by default
* DEP-210 Upgrade visibility dashboard
    * [materialize-monitoring#294](https://github.com/MaterializeInc/materialize-monitoring/pull/294)
    * Adds a new mz-env-upgrade dashboard, enabled by default
        * Requires materialize v26.41.0
    * Enable sql scrapers by default

## Dashboards v0.13.0

* DEP-240 Ensure kube-state-metrics metrics do not have namespace overwritten
    * [materialize-monitoring#297](https://github.com/MaterializeInc/materialize-monitoring/pull/297)
    * regression: kube-state-metrics were namespaced as `export_namespace=$target` with `namespace=monitoring` on all because the scraper overwrote that label with the namespace KSM was running in
* DEP-209 Create a dashboard for Materialize logs and events
    * [materialize-monitoring#296](https://github.com/MaterializeInc/materialize-monitoring/pull/296)
    * Adds the new mz-mon-env-logs dashboard, installed by default
* DEP-210 Upgrade visibility dashboard
    * [materialize-monitoring#294](https://github.com/MaterializeInc/materialize-monitoring/pull/294)
    * Adds a new mz-env-upgrade dashboard, enabled by default
        * Requires materialize v26.41.0
    * Enable sql scrapers by default

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Release mzmon-lib (shared library) v0.11.0
        * [materialize-monitoring#290](https://github.com/MaterializeInc/materialize-monitoring/pull/290)
    * DEP-222 Remove the old python implementation for dashboards fully
        * [materialize-monitoring#291](https://github.com/MaterializeInc/materialize-monitoring/pull/291)

## mzmon-lib (shared library) v0.11.0

* DEP-222 Remove the old python implementation for dashboards fully
    * [materialize-monitoring#291](https://github.com/MaterializeInc/materialize-monitoring/pull/291)
* Release Dashboards v0.12.0
    * [materialize-monitoring#46](https://github.com/MaterializeInc/materialize-monitoring/pull/46)

## materialize-monitoring (Helm chart + Terraform module) v0.20.0

* Update Helm release alloy to v1.12.1
    * [materialize-monitoring#279](https://github.com/MaterializeInc/materialize-monitoring/pull/279)
    * [`v1.12.1`](https://redirect.github.com/grafana/helm-charts/releases/tag/alloy-1.12.1)
    * [`v1.12.0`](https://redirect.github.com/grafana/helm-charts/releases/tag/tempo-1.12.0)
* DEP-240 Ensure kube-state-metrics metrics do not have namespace overwritten
    * [materialize-monitoring#297](https://github.com/MaterializeInc/materialize-monitoring/pull/297)
    * regression: kube-state-metrics were namespaced as `export_namespace=$target` with `namespace=monitoring` on all because the scraper overwrote that label with the namespace KSM was running in
* DEP-210 Upgrade visibility dashboard
    * [materialize-monitoring#294](https://github.com/MaterializeInc/materialize-monitoring/pull/294)
    * Adds a new mz-env-upgrade dashboard, enabled by default
        * Requires materialize v26.41.0
    * Enable sql scrapers by default

### Dependencies

* Included Dashboards @ v0.13.0..v0.14.0
    * DEP-209 Create a dashboard for Materialize logs and events
        * [materialize-monitoring#296](https://github.com/MaterializeInc/materialize-monitoring/pull/296)
        * Adds the new mz-mon-env-logs dashboard, installed by default
    * DEP-222 Port Materialize Environment Overview to rust sdk
        * [materialize-monitoring#285](https://github.com/MaterializeInc/materialize-monitoring/pull/285)
        * Dashboards have been rewritten under a different dashboard framework
            * Dashboard queries have adopted queries from our query registry
    * DEP-222 Rust implementation of Grafana Dashboard framework
        * [materialize-monitoring#280](https://github.com/MaterializeInc/materialize-monitoring/pull/280)
* Included Pipelines @ v0.12.0..v0.13.0
    * DEP-241 Remove deprecated alias `k8s_*` labels from logging pipeline; drop pod to metadata only
        * [materialize-monitoring#300](https://github.com/MaterializeInc/materialize-monitoring/pull/300)
        * **Removed:** the `k8s_namespace`, `k8s_app`, and `k8s_container` Loki stream labels, deprecated to consumers in April, 2026. Use `namespace`, `app` and `container` respectively
        * **Removed:** the `k8s_pod` label has been fully removed with expectation to use the `pod` _structured metadata_. Prefer the `namespace` and `app` labels for label filters. Remember that you can always filter by structured metadata like `{app="my-app"} | pod="my-app-pod-12345"`
* Included Prometheus Scrapers @ v0.4.0..v0.5.0
* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * Release mzmon-lib (shared library) v0.11.0
        * [materialize-monitoring#290](https://github.com/MaterializeInc/materialize-monitoring/pull/290)
    * DEP-222 Remove the old python implementation for dashboards fully
        * [materialize-monitoring#291](https://github.com/MaterializeInc/materialize-monitoring/pull/291)
    * Release Dashboards v0.12.0
        * [materialize-monitoring#46](https://github.com/MaterializeInc/materialize-monitoring/pull/46)
    * Release mzmon-lib (shared library) v0.10.0
        * [materialize-monitoring#201](https://github.com/MaterializeInc/materialize-monitoring/pull/201)
    * DEP-222 Add generated grafana models
        * [materialize-monitoring#282](https://github.com/MaterializeInc/materialize-monitoring/pull/282)
    * DEP-238 Refresh vendored grafana foundation sdk schemas; keep updated
        * [materialize-monitoring#275](https://github.com/MaterializeInc/materialize-monitoring/pull/275)

## materialize-monitoring (Helm chart + Terraform module) v0.19.0

* DEP-232 Support multiple prometheus RemoteWrite destinations
    * [materialize-monitoring#272](https://github.com/MaterializeInc/materialize-monitoring/pull/272)
    * terraform: add new variables for tuning prometheus remote_write destinations (as a map)
    * **breaking** helm: move prometheusRemoteEntries destinations down one to a keyed map `pipeline.metrics.gateway.destination.prometheusRemoteWrite` -> `pipeline.metrics.gateway.destination.prometheusRemoteWrite.thanos`
* Ensure auto-format on version-update PRs does not update Chart.lock
    * [materialize-monitoring#262](https://github.com/MaterializeInc/materialize-monitoring/pull/262)
* Update Helm release metrics-server to ^3.14.0
    * [materialize-monitoring#260](https://github.com/MaterializeInc/materialize-monitoring/pull/260)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.11.0..v0.12.0
    * DEP-127 Policy for deprecations and breaking changes
        * [materialize-monitoring#271](https://github.com/MaterializeInc/materialize-monitoring/pull/271)
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * DEP-237 Support additional release notes in changelogs
        * [materialize-monitoring#268](https://github.com/MaterializeInc/materialize-monitoring/pull/268)

## materialize-monitoring (Helm chart + Terraform module) v0.18.1

* Fix snapshots and memcached registry in latest loki
    * [materialize-monitoring#257](https://github.com/MaterializeInc/materialize-monitoring/pull/257)

## Pipelines v0.12.0

* DEP-241 Remove deprecated alias `k8s_*` labels from logging pipeline; drop pod to metadata only
    * [materialize-monitoring#300](https://github.com/MaterializeInc/materialize-monitoring/pull/300)
    * **Removed:** the `k8s_namespace`, `k8s_app`, and `k8s_container` Loki stream labels, deprecated to consumers in April, 2026. Use `namespace`, `app` and `container` respectively
    * **Removed:** the `k8s_pod` label has been fully removed with expectation to use the `pod` _structured metadata_. Prefer the `namespace` and `app` labels for label filters. Remember that you can always filter by structured metadata like `{app="my-app"} | pod="my-app-pod-12345"`
* DEP-210 Upgrade visibility dashboard
    * [materialize-monitoring#294](https://github.com/MaterializeInc/materialize-monitoring/pull/294)
    * Adds a new mz-env-upgrade dashboard, enabled by default
        * Requires materialize v26.41.0
    * Enable sql scrapers by default
* DEP-232 Support multiple prometheus RemoteWrite destinations
    * [materialize-monitoring#272](https://github.com/MaterializeInc/materialize-monitoring/pull/272)
    * terraform: add new variables for tuning prometheus remote_write destinations (as a map)
    * **breaking** helm: move prometheusRemoteEntries destinations down one to a keyed map `pipeline.metrics.gateway.destination.prometheusRemoteWrite` -> `pipeline.metrics.gateway.destination.prometheusRemoteWrite.thanos`
* DEP-127 Policy for deprecations and breaking changes
    * [materialize-monitoring#271](https://github.com/MaterializeInc/materialize-monitoring/pull/271)

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * DEP-240 Ensure kube-state-metrics metrics do not have namespace overwritten
        * [materialize-monitoring#297](https://github.com/MaterializeInc/materialize-monitoring/pull/297)
        * regression: kube-state-metrics were namespaced as `export_namespace=$target` with `namespace=monitoring` on all because the scraper overwrote that label with the namespace KSM was running in
    * DEP-209 Create a dashboard for Materialize logs and events
        * [materialize-monitoring#296](https://github.com/MaterializeInc/materialize-monitoring/pull/296)
        * Adds the new mz-mon-env-logs dashboard, installed by default
    * Release mzmon-lib (shared library) v0.11.0
        * [materialize-monitoring#290](https://github.com/MaterializeInc/materialize-monitoring/pull/290)
    * DEP-222 Remove the old python implementation for dashboards fully
        * [materialize-monitoring#291](https://github.com/MaterializeInc/materialize-monitoring/pull/291)
    * Release Dashboards v0.12.0
        * [materialize-monitoring#46](https://github.com/MaterializeInc/materialize-monitoring/pull/46)
    * Release mzmon-lib (shared library) v0.10.0
        * [materialize-monitoring#201](https://github.com/MaterializeInc/materialize-monitoring/pull/201)
    * DEP-222 Port Materialize Environment Overview to rust sdk
        * [materialize-monitoring#285](https://github.com/MaterializeInc/materialize-monitoring/pull/285)
        * Dashboards have been rewritten under a different dashboard framework
            * Dashboard queries have adopted queries from our query registry
    * DEP-222 Rust implementation of Grafana Dashboard framework
        * [materialize-monitoring#280](https://github.com/MaterializeInc/materialize-monitoring/pull/280)
    * DEP-222 Add generated grafana models
        * [materialize-monitoring#282](https://github.com/MaterializeInc/materialize-monitoring/pull/282)
    * DEP-238 Refresh vendored grafana foundation sdk schemas; keep updated
        * [materialize-monitoring#275](https://github.com/MaterializeInc/materialize-monitoring/pull/275)
    * DEP-237 Support additional release notes in changelogs
        * [materialize-monitoring#268](https://github.com/MaterializeInc/materialize-monitoring/pull/268)

## materialize-monitoring (Helm chart + Terraform module) v0.18.0

* DEP-195 Implement TLS across stack
    * [materialize-monitoring#254](https://github.com/MaterializeInc/materialize-monitoring/pull/254)
* DEP-192 Implement networkpolicies across applications
    * [materialize-monitoring#252](https://github.com/MaterializeInc/materialize-monitoring/pull/252)
* Update docker.io/grafana/grafana Docker tag to v13.2.0
    * [materialize-monitoring#253](https://github.com/MaterializeInc/materialize-monitoring/pull/253)
* Update astral-sh/setup-uv action to v10
    * [materialize-monitoring#240](https://github.com/MaterializeInc/materialize-monitoring/pull/240)
* Provide Datadog queries in documentation
    * [materialize-monitoring#249](https://github.com/MaterializeInc/materialize-monitoring/pull/249)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.11.0..v0.12.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * Update Rust crate jsonschema to v0.49.9
        * [materialize-monitoring#209](https://github.com/MaterializeInc/materialize-monitoring/pull/209)

## materialize-monitoring (Helm chart + Terraform module) v0.17.0

* DEP-204 Expose OTLP and Datadog configs to Terraform
    * [materialize-monitoring#247](https://github.com/MaterializeInc/materialize-monitoring/pull/247)

## Container Images v0.4.0

* Update dependency grafana/alloy to v1.19.2
    * [materialize-monitoring#278](https://github.com/MaterializeInc/materialize-monitoring/pull/278)
    * [`v1.19.2`](https://redirect.github.com/grafana/alloy/releases/tag/v1.19.2)
    * [`v1.19.0`](https://redirect.github.com/grafana/alloy/releases/tag/v1.19.0)
* Update debian:13 Docker digest to f324c7f
    * [materialize-monitoring#287](https://github.com/MaterializeInc/materialize-monitoring/pull/287)

## materialize-monitoring (Helm chart + Terraform module) v0.16.2

* DEP-231 Document and provide examples for DHI and Chainguard images
    * [materialize-monitoring#245](https://github.com/MaterializeInc/materialize-monitoring/pull/245)
* DEP-195 Proposal for TLS authentication
    * [materialize-monitoring#244](https://github.com/MaterializeInc/materialize-monitoring/pull/244)
* DEP-203 DEP-185 Run E2E tests against Tier 2 Terraform; support static s3 creds
    * [materialize-monitoring#241](https://github.com/MaterializeInc/materialize-monitoring/pull/241)
* DEP-230 Fix node logs on bottlerocket
    * [materialize-monitoring#239](https://github.com/MaterializeInc/materialize-monitoring/pull/239)
* DEP-185 Add an E2E test suite
    * [materialize-monitoring#233](https://github.com/MaterializeInc/materialize-monitoring/pull/233)
* DEP-230 Fixes for collecting node logs (journald)
    * [materialize-monitoring#234](https://github.com/MaterializeInc/materialize-monitoring/pull/234)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.10.0..v0.11.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0

## materialize-monitoring (Helm chart + Terraform module) v0.16.1

* DEP-227 DEP-197 Fix s3 endpoint; agent tolerations; relax gateway HPA; add pre-delete for GFx resources
    * [materialize-monitoring#231](https://github.com/MaterializeInc/materialize-monitoring/pull/231)

## Pipelines v0.11.0

* DEP-195 Implement TLS across stack
    * [materialize-monitoring#254](https://github.com/MaterializeInc/materialize-monitoring/pull/254)

### Dependencies

* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * Update Rust crate jsonschema to v0.49.9
        * [materialize-monitoring#209](https://github.com/MaterializeInc/materialize-monitoring/pull/209)
    * Provide Datadog queries in documentation
        * [materialize-monitoring#249](https://github.com/MaterializeInc/materialize-monitoring/pull/249)
    * DEP-185 Add an E2E test suite
        * [materialize-monitoring#233](https://github.com/MaterializeInc/materialize-monitoring/pull/233)

## Container Images v0.3.0

* DEP-230 Fixes for collecting node logs (journald)
    * [materialize-monitoring#234](https://github.com/MaterializeInc/materialize-monitoring/pull/234)
* Update debian:13 Docker digest to 34cd9e9
    * [materialize-monitoring#212](https://github.com/MaterializeInc/materialize-monitoring/pull/212)

## materialize-monitoring (Helm chart + Terraform module) v0.16.0

* Update loki helm chart to v18.8.0
    * [materialize-monitoring#225](https://github.com/MaterializeInc/materialize-monitoring/pull/225)
* Update ghcr.io/materializeinc/mzmon-alloy Docker tag to v1.18.1
    * [materialize-monitoring#224](https://github.com/MaterializeInc/materialize-monitoring/pull/224)
* Ensure thanos fits onto default self-managed nodes
    * [materialize-monitoring#223](https://github.com/MaterializeInc/materialize-monitoring/pull/223)
* DEP-187 Scrape cadvisor from kubelet instead of via daemonset
    * [materialize-monitoring#222](https://github.com/MaterializeInc/materialize-monitoring/pull/222)
* Update docker.io/grafana/grafana Docker tag to v13.1.3
    * [materialize-monitoring#221](https://github.com/MaterializeInc/materialize-monitoring/pull/221)
* DEP-190 Provide separate sizing profiles for thanos
    * [materialize-monitoring#210](https://github.com/MaterializeInc/materialize-monitoring/pull/210)
* Update docker.io/grafana/grafana Docker tag to v13.1.2
    * [materialize-monitoring#208](https://github.com/MaterializeInc/materialize-monitoring/pull/208)
* Convert raw blocks into structured configs
    * [materialize-monitoring#203](https://github.com/MaterializeInc/materialize-monitoring/pull/203)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.10.0..v0.11.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * Update Rust crate jsonschema to v0.49.4
        * [materialize-monitoring#206](https://github.com/MaterializeInc/materialize-monitoring/pull/206)

## Pipelines v0.10.0

* DEP-187 Scrape cadvisor from kubelet instead of via daemonset
    * [materialize-monitoring#222](https://github.com/MaterializeInc/materialize-monitoring/pull/222)
* Convert raw blocks into structured configs
    * [materialize-monitoring#203](https://github.com/MaterializeInc/materialize-monitoring/pull/203)

### Dependencies

* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * DEP-190 Provide separate sizing profiles for thanos
        * [materialize-monitoring#210](https://github.com/MaterializeInc/materialize-monitoring/pull/210)
    * Update Rust crate jsonschema to v0.49.4
        * [materialize-monitoring#206](https://github.com/MaterializeInc/materialize-monitoring/pull/206)

## materialize-monitoring (Helm chart + Terraform module) v0.15.0

* CLO-180 Support sidechannel logging path (agent doesn't read its own logs)
    * [materialize-monitoring#202](https://github.com/MaterializeInc/materialize-monitoring/pull/202)
* DEP-187 Collect cAdvisor metrics with Alloy
    * [materialize-monitoring#200](https://github.com/MaterializeInc/materialize-monitoring/pull/200)
* Upgrade all subcharts to latest version (Loki 15->18, etc)
    * [materialize-monitoring#198](https://github.com/MaterializeInc/materialize-monitoring/pull/198)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.9.0..v0.10.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0

## mzmon-lib (shared library) v0.10.0

* DEP-222 Port Materialize Environment Overview to rust sdk
    * [materialize-monitoring#285](https://github.com/MaterializeInc/materialize-monitoring/pull/285)
    * Dashboards have been rewritten under a different dashboard framework
        * Dashboard queries have adopted queries from our query registry
* DEP-222 Rust implementation of Grafana Dashboard framework
    * [materialize-monitoring#280](https://github.com/MaterializeInc/materialize-monitoring/pull/280)
* DEP-222 Add generated grafana models
    * [materialize-monitoring#282](https://github.com/MaterializeInc/materialize-monitoring/pull/282)
* DEP-238 Refresh vendored grafana foundation sdk schemas; keep updated
    * [materialize-monitoring#275](https://github.com/MaterializeInc/materialize-monitoring/pull/275)
* DEP-127 Policy for deprecations and breaking changes
    * [materialize-monitoring#271](https://github.com/MaterializeInc/materialize-monitoring/pull/271)
* DEP-237 Support additional release notes in changelogs
    * [materialize-monitoring#268](https://github.com/MaterializeInc/materialize-monitoring/pull/268)
* Update Rust crate rustls-pki-types to v1.15.1
    * [materialize-monitoring#256](https://github.com/MaterializeInc/materialize-monitoring/pull/256)
* DEP-195 Implement TLS across stack
    * [materialize-monitoring#254](https://github.com/MaterializeInc/materialize-monitoring/pull/254)
* Update Rust crate jsonschema to v0.49.9
    * [materialize-monitoring#209](https://github.com/MaterializeInc/materialize-monitoring/pull/209)
    * [`v0.49.9`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0499---2026-08-09)
    * [`v0.49.8`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0498---2026-08-08)
    * [`v0.49.7`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0497---2026-08-07)
    * [`v0.49.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0496---2026-08-06)
    * [`v0.49.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0495---2026-08-05)
* Provide Datadog queries in documentation
    * [materialize-monitoring#249](https://github.com/MaterializeInc/materialize-monitoring/pull/249)
* DEP-185 Add an E2E test suite
    * [materialize-monitoring#233](https://github.com/MaterializeInc/materialize-monitoring/pull/233)
* Update Rust crate thiserror to v2.0.20
    * [materialize-monitoring#229](https://github.com/MaterializeInc/materialize-monitoring/pull/229)
    * [`v2.0.20`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.20)
* DEP-187 Scrape cadvisor from kubelet instead of via daemonset
    * [materialize-monitoring#222](https://github.com/MaterializeInc/materialize-monitoring/pull/222)
* Update Rust crate clap to v4.6.6
    * [materialize-monitoring#219](https://github.com/MaterializeInc/materialize-monitoring/pull/219)
    * [`v4.6.6`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#466---2026-08-06)
* DEP-190 Provide separate sizing profiles for thanos
    * [materialize-monitoring#210](https://github.com/MaterializeInc/materialize-monitoring/pull/210)
* Update Rust crate jsonschema to v0.49.4
    * [materialize-monitoring#206](https://github.com/MaterializeInc/materialize-monitoring/pull/206)
    * [`v0.49.4`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0494---2026-08-04)
* Convert raw blocks into structured configs
    * [materialize-monitoring#203](https://github.com/MaterializeInc/materialize-monitoring/pull/203)
* DEP-187 Collect cAdvisor metrics with Alloy
    * [materialize-monitoring#200](https://github.com/MaterializeInc/materialize-monitoring/pull/200)

## materialize-monitoring (Helm chart + Terraform module) v0.14.0

* DEP-188 Add node-exporter; support priorityClasses
    * [materialize-monitoring#196](https://github.com/MaterializeInc/materialize-monitoring/pull/196)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.8.0..v0.9.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * Release mzmon-lib (shared library) v0.9.0
        * [materialize-monitoring#114](https://github.com/MaterializeInc/materialize-monitoring/pull/114)

## materialize-monitoring (Helm chart + Terraform module) v0.13.1

* CLO-111 Remaining fixes for grafana LB/persistence
    * [materialize-monitoring#194](https://github.com/MaterializeInc/materialize-monitoring/pull/194)

## materialize-monitoring (Helm chart + Terraform module) v0.13.0

* Update docker.io/grafana/grafana Docker tag to v13.1.1
    * [materialize-monitoring#193](https://github.com/MaterializeInc/materialize-monitoring/pull/193)
* CLO-111 DEP-202 DEP-196 Production defaults for Grafana
    * [materialize-monitoring#192](https://github.com/MaterializeInc/materialize-monitoring/pull/192)
* More documentation cleanups
    * [materialize-monitoring#187](https://github.com/MaterializeInc/materialize-monitoring/pull/187)

## materialize-monitoring (Helm chart + Terraform module) v0.12.0

* DEP-184 Add Azure Profiles and TF Module Support
    * [materialize-monitoring#183](https://github.com/MaterializeInc/materialize-monitoring/pull/183)

## materialize-monitoring (Helm chart + Terraform module) v0.11.1

* DEP-186 Add an E2E suite for kind + helm/tf
    * [materialize-monitoring#181](https://github.com/MaterializeInc/materialize-monitoring/pull/181)
* DEP-123 Support GCM and handle alloy rolls
    * [materialize-monitoring#179](https://github.com/MaterializeInc/materialize-monitoring/pull/179)

## materialize-monitoring (Helm chart + Terraform module) v0.11.0

* DEP-182 Remaining fixes to get GCP TF working
    * [materialize-monitoring#177](https://github.com/MaterializeInc/materialize-monitoring/pull/177)

## materialize-monitoring (Helm chart + Terraform module) v0.10.0

* DEP-182 materialize-monitoring Terraform Module
    * [materialize-monitoring#171](https://github.com/MaterializeInc/materialize-monitoring/pull/171)

## materialize-monitoring (Helm chart + Terraform module) v0.9.0

* DEP-191 Improve validation for thanos and alloy
    * [materialize-monitoring#170](https://github.com/MaterializeInc/materialize-monitoring/pull/170)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
* Included Pipelines @ v0.8.0..v0.9.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * Update dependency uv_build to >=0.12,<0.13
        * [materialize-monitoring#168](https://github.com/MaterializeInc/materialize-monitoring/pull/168)
    * Update Rust crate jsonschema to 0.49.0
        * [materialize-monitoring#134](https://github.com/MaterializeInc/materialize-monitoring/pull/134)

## materialize-monitoring Optional CRDs v0.4.0

* Update Grafana to 13.3.2 and the Grafana Operator to v5.26.0
    * [materialize-monitoring#782](https://github.com/MaterializeInc/materialize-monitoring/pull/782)
    * **Upgrade `materialize-monitoring-crds` before `materialize-monitoring`.** Grafana Operator `v5.26.0` watches the new `GrafanaSilence` kind and fails to start until its CRD exists. The Terraform module already applies the CRDs release first.
    * Grafana moves to `13.3.2`, a security release that fixes CVE-2026-107561 and CVE-2026-88960.
    * Grafana Operator moves to `v5.26.0`, with its chart:
        * The new `GrafanaSilence` CRD manages silences in Grafana Alerting. The CRDs chart installs it; `grafana-operator-crds.crds.grafanasilences.enabled` turns it off.
        * The operator rejects a `GrafanaDashboard` that holds a v2 dashboard document before calling Grafana. Deliver v2 dashboards with `GrafanaManifest`, as the bundled dashboards do.
        * `GrafanaNotificationPolicy` routes are ordered deterministically, and `GrafanaMuteTiming` entries stay in the `Grafana` status across operator restarts.
    * The `grafana` subchart moves to `14.5.0`, which changes nothing this chart renders.
* Split the dashboards chart into one chart per Grafana folder
    * [materialize-monitoring#585](https://github.com/MaterializeInc/materialize-monitoring/pull/585)
    * The dashboards ship in three charts, one per Grafana folder: `materialize-monitoring-dashboards` for the Materialize environment (`env-*`), `materialize-monitoring-dashboards-infra` for the platform underneath it, and `materialize-monitoring-dashboards-meta` for Alloy, Loki, and Thanos.
        * The Terraform module installs all three, with no variable changes.
        * If you install with Helm directly, upgrading `materialize-monitoring-dashboards` removes the infrastructure and meta-monitoring dashboards from it. To keep them, install `materialize-monitoring-dashboards-infra` and `materialize-monitoring-dashboards-meta` after that upgrade.
        * Each chart's `selected` defaults to `["*"]`, and its `grafana.folderUids` default names only its own folder. Pass the same values file to all three; each ignores folder entries it doesn't use.
        * Dashboard UIDs, titles, and links don't change.
* Update grafana-operator to v5.25.0
    * [materialize-monitoring#460](https://github.com/MaterializeInc/materialize-monitoring/pull/460)
* Renovate: unblock pending updates, automerge crates, split lock files; DEP-324 pin subchart images
    * [materialize-monitoring#446](https://github.com/MaterializeInc/materialize-monitoring/pull/446)
    * Every subchart image the chart renders under its shipped profiles is now pinned in `values.yaml` (`loki.loki.image`, `loki.lokiCanary.image`, `loki.memcached.image`, `loki.memcachedExporter.image`, `loki.sidecar.image`, `thanos.global.image`, `grafana-operator.image`, `kube-state-metrics.image`, `metrics-server.image`, `grafana.initChownData.image`). Rendered images are unchanged. These are the subcharts' own value paths, so existing overrides keep applying.
* Ensure auto-format on version-update PRs does not update Chart.lock
    * [materialize-monitoring#262](https://github.com/MaterializeInc/materialize-monitoring/pull/262)
* Upgrade all subcharts to latest version (Loki 15->18, etc)
    * [materialize-monitoring#198](https://github.com/MaterializeInc/materialize-monitoring/pull/198)
* More documentation cleanups
    * [materialize-monitoring#187](https://github.com/MaterializeInc/materialize-monitoring/pull/187)

## materialize-monitoring Helm Chart v0.8.0

* CLO-111 Grafana Documentation with datasources and bundled resources
    * [materialize-monitoring#164](https://github.com/MaterializeInc/materialize-monitoring/pull/164)
* Move grafana-operator CRDs into the materialize-monitoring-crds chart
    * [materialize-monitoring#161](https://github.com/MaterializeInc/materialize-monitoring/pull/161)
* CLO-153 Add profile example for otel pipelines
    * [materialize-monitoring#159](https://github.com/MaterializeInc/materialize-monitoring/pull/159)

## Pipelines v0.9.0

* CLO-180 Support sidechannel logging path (agent doesn't read its own logs)
    * [materialize-monitoring#202](https://github.com/MaterializeInc/materialize-monitoring/pull/202)
* DEP-187 Collect cAdvisor metrics with Alloy
    * [materialize-monitoring#200](https://github.com/MaterializeInc/materialize-monitoring/pull/200)
* DEP-188 Add node-exporter; support priorityClasses
    * [materialize-monitoring#196](https://github.com/MaterializeInc/materialize-monitoring/pull/196)

### Dependencies

* Included mzmon-lib (shared library) @ v0.9.0..v0.10.0
    * Release mzmon-lib (shared library) v0.9.0
        * [materialize-monitoring#114](https://github.com/MaterializeInc/materialize-monitoring/pull/114)
    * Update dependency uv_build to >=0.12,<0.13
        * [materialize-monitoring#168](https://github.com/MaterializeInc/materialize-monitoring/pull/168)
    * Update Rust crate jsonschema to 0.49.0
        * [materialize-monitoring#134](https://github.com/MaterializeInc/materialize-monitoring/pull/134)
    * Update Rust crate glob to v0.3.4
        * [materialize-monitoring#149](https://github.com/MaterializeInc/materialize-monitoring/pull/149)

## Pipelines v0.8.0

* CLO-152 Support splitting metrics into tiers
    * [materialize-monitoring#151](https://github.com/MaterializeInc/materialize-monitoring/pull/151)

### Dependencies

* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * Update Rust crate regex to v1.13.1
        * [materialize-monitoring#133](https://github.com/MaterializeInc/materialize-monitoring/pull/133)
    * CLO-152 Support importance axis for extracted metrics
        * [materialize-monitoring#132](https://github.com/MaterializeInc/materialize-monitoring/pull/132)
    * Update Rust crate tokio to v1.52.4
        * [materialize-monitoring#131](https://github.com/MaterializeInc/materialize-monitoring/pull/131)
    * Port metric registry to rust
        * [materialize-monitoring#129](https://github.com/MaterializeInc/materialize-monitoring/pull/129)
    * Implement a Query Registry for reducing total metric set
        * [materialize-monitoring#125](https://github.com/MaterializeInc/materialize-monitoring/pull/125)
    * Update Rust crate clap to v4.6.2
        * [materialize-monitoring#124](https://github.com/MaterializeInc/materialize-monitoring/pull/124)

## Prometheus Scrapers v0.4.0

### Dependencies

* Included mzmon-lib (shared library) @ v0.11.0..v0.12.0
    * DEP-240 Ensure kube-state-metrics metrics do not have namespace overwritten
        * [materialize-monitoring#297](https://github.com/MaterializeInc/materialize-monitoring/pull/297)
        * regression: kube-state-metrics were namespaced as `export_namespace=$target` with `namespace=monitoring` on all because the scraper overwrote that label with the namespace KSM was running in
    * DEP-209 Create a dashboard for Materialize logs and events
        * [materialize-monitoring#296](https://github.com/MaterializeInc/materialize-monitoring/pull/296)
        * Adds the new mz-mon-env-logs dashboard, installed by default
    * DEP-210 Upgrade visibility dashboard
        * [materialize-monitoring#294](https://github.com/MaterializeInc/materialize-monitoring/pull/294)
        * Adds a new mz-env-upgrade dashboard, enabled by default
            * Requires materialize v26.41.0
        * Enable sql scrapers by default
    * Release mzmon-lib (shared library) v0.11.0
        * [materialize-monitoring#290](https://github.com/MaterializeInc/materialize-monitoring/pull/290)
    * DEP-222 Remove the old python implementation for dashboards fully
        * [materialize-monitoring#291](https://github.com/MaterializeInc/materialize-monitoring/pull/291)
    * Release Dashboards v0.12.0
        * [materialize-monitoring#46](https://github.com/MaterializeInc/materialize-monitoring/pull/46)
    * Release mzmon-lib (shared library) v0.10.0
        * [materialize-monitoring#201](https://github.com/MaterializeInc/materialize-monitoring/pull/201)
    * DEP-222 Port Materialize Environment Overview to rust sdk
        * [materialize-monitoring#285](https://github.com/MaterializeInc/materialize-monitoring/pull/285)
        * Dashboards have been rewritten under a different dashboard framework
            * Dashboard queries have adopted queries from our query registry
    * DEP-222 Rust implementation of Grafana Dashboard framework
        * [materialize-monitoring#280](https://github.com/MaterializeInc/materialize-monitoring/pull/280)
    * DEP-222 Add generated grafana models
        * [materialize-monitoring#282](https://github.com/MaterializeInc/materialize-monitoring/pull/282)
    * DEP-238 Refresh vendored grafana foundation sdk schemas; keep updated
        * [materialize-monitoring#275](https://github.com/MaterializeInc/materialize-monitoring/pull/275)
    * DEP-127 Policy for deprecations and breaking changes
        * [materialize-monitoring#271](https://github.com/MaterializeInc/materialize-monitoring/pull/271)
    * DEP-237 Support additional release notes in changelogs
        * [materialize-monitoring#268](https://github.com/MaterializeInc/materialize-monitoring/pull/268)
    * Update Rust crate rustls-pki-types to v1.15.1
        * [materialize-monitoring#256](https://github.com/MaterializeInc/materialize-monitoring/pull/256)
    * DEP-195 Implement TLS across stack
        * [materialize-monitoring#254](https://github.com/MaterializeInc/materialize-monitoring/pull/254)
    * Update Rust crate jsonschema to v0.49.9
        * [materialize-monitoring#209](https://github.com/MaterializeInc/materialize-monitoring/pull/209)
        * [`v0.49.9`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0499---2026-08-09)
        * [`v0.49.8`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0498---2026-08-08)
        * [`v0.49.7`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0497---2026-08-07)
        * [`v0.49.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0496---2026-08-06)
        * [`v0.49.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0495---2026-08-05)
    * Provide Datadog queries in documentation
        * [materialize-monitoring#249](https://github.com/MaterializeInc/materialize-monitoring/pull/249)
    * DEP-185 Add an E2E test suite
        * [materialize-monitoring#233](https://github.com/MaterializeInc/materialize-monitoring/pull/233)
    * Update Rust crate thiserror to v2.0.20
        * [materialize-monitoring#229](https://github.com/MaterializeInc/materialize-monitoring/pull/229)
        * [`v2.0.20`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.20)
    * DEP-187 Scrape cadvisor from kubelet instead of via daemonset
        * [materialize-monitoring#222](https://github.com/MaterializeInc/materialize-monitoring/pull/222)
    * Update Rust crate clap to v4.6.6
        * [materialize-monitoring#219](https://github.com/MaterializeInc/materialize-monitoring/pull/219)
        * [`v4.6.6`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#466---2026-08-06)
    * DEP-190 Provide separate sizing profiles for thanos
        * [materialize-monitoring#210](https://github.com/MaterializeInc/materialize-monitoring/pull/210)
    * Update Rust crate jsonschema to v0.49.4
        * [materialize-monitoring#206](https://github.com/MaterializeInc/materialize-monitoring/pull/206)
        * [`v0.49.4`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0494---2026-08-04)
    * Convert raw blocks into structured configs
        * [materialize-monitoring#203](https://github.com/MaterializeInc/materialize-monitoring/pull/203)
    * DEP-187 Collect cAdvisor metrics with Alloy
        * [materialize-monitoring#200](https://github.com/MaterializeInc/materialize-monitoring/pull/200)
    * Release mzmon-lib (shared library) v0.9.0
        * [materialize-monitoring#114](https://github.com/MaterializeInc/materialize-monitoring/pull/114)
    * DEP-188 Add node-exporter; support priorityClasses
        * [materialize-monitoring#196](https://github.com/MaterializeInc/materialize-monitoring/pull/196)
    * Update Rust crate clap to v4.6.5
        * [materialize-monitoring#190](https://github.com/MaterializeInc/materialize-monitoring/pull/190)
        * [`v4.6.5`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.4...clap_complete-v4.6.5)
    * Update dependency uv_build to >=0.12,<0.13
        * [materialize-monitoring#168](https://github.com/MaterializeInc/materialize-monitoring/pull/168)
        * [`v0.12.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0120)
    * Update Rust crate jsonschema to 0.49.0
        * [materialize-monitoring#134](https://github.com/MaterializeInc/materialize-monitoring/pull/134)
        * [`v0.49.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0492---2026-07-28)
        * [`v0.49.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0491---2026-07-25)
        * [`v0.49.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0490---2026-07-25)
        * [`v0.48.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0485---2026-07-22)
        * [`v0.48.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0482---2026-07-21)
        * [`v0.48.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0481---2026-07-17)
        * [`v0.48.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0480---2026-07-16)
    * Update Rust crate glob to v0.3.4
        * [materialize-monitoring#149](https://github.com/MaterializeInc/materialize-monitoring/pull/149)
        * [`v0.3.4`](https://redirect.github.com/rust-lang/glob/blob/HEAD/CHANGELOG.md#034---2026-07-21)
    * Update Rust crate tokio to v1.53.1
        * [materialize-monitoring#147](https://github.com/MaterializeInc/materialize-monitoring/pull/147)
        * [`v1.53.1`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.1): Tokio v1.53.1
    * Update Rust crate clap to v4.6.4
        * [materialize-monitoring#146](https://github.com/MaterializeInc/materialize-monitoring/pull/146)
        * [`v4.6.4`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#464---2026-07-21)
        * [`v4.6.3`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#463---2026-07-20)
    * CLO-152 Support splitting metrics into tiers
        * [materialize-monitoring#151](https://github.com/MaterializeInc/materialize-monitoring/pull/151)
    * Update Rust crate thiserror to v2.0.19
        * [materialize-monitoring#143](https://github.com/MaterializeInc/materialize-monitoring/pull/143)
        * [`v2.0.19`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.19)
    * Update Rust crate tokio to v1.53.0
        * [materialize-monitoring#139](https://github.com/MaterializeInc/materialize-monitoring/pull/139)
        * [`v1.53.0`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.0): Tokio v1.53.0
    * Update Rust crate serde to v1.0.229
        * [materialize-monitoring#142](https://github.com/MaterializeInc/materialize-monitoring/pull/142)
        * [`v1.0.229`](https://redirect.github.com/serde-rs/serde/releases/tag/v1.0.229)
    * Update Rust crate anyhow to v1.0.104
        * [materialize-monitoring#141](https://github.com/MaterializeInc/materialize-monitoring/pull/141)
        * [`v1.0.104`](https://redirect.github.com/dtolnay/anyhow/releases/tag/1.0.104)
    * Update Rust crate serde_json to v1.0.151
        * [materialize-monitoring#144](https://github.com/MaterializeInc/materialize-monitoring/pull/144)
        * [`v1.0.151`](https://redirect.github.com/serde-rs/json/releases/tag/v1.0.151)
    * Update Rust crate regex to v1.13.1
        * [materialize-monitoring#133](https://github.com/MaterializeInc/materialize-monitoring/pull/133)
        * [`v1.13.1`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1131-2026-07-15)
        * [`v1.13.0`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1130-2026-07-09)
        * [`v1.12.4`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1124-2025-06-09)
    * CLO-152 Support importance axis for extracted metrics
        * [materialize-monitoring#132](https://github.com/MaterializeInc/materialize-monitoring/pull/132)
    * Update Rust crate tokio to v1.52.4
        * [materialize-monitoring#131](https://github.com/MaterializeInc/materialize-monitoring/pull/131)
    * Port metric registry to rust
        * [materialize-monitoring#129](https://github.com/MaterializeInc/materialize-monitoring/pull/129)
    * Implement a Query Registry for reducing total metric set
        * [materialize-monitoring#125](https://github.com/MaterializeInc/materialize-monitoring/pull/125)
    * Update Rust crate clap to v4.6.2
        * [materialize-monitoring#124](https://github.com/MaterializeInc/materialize-monitoring/pull/124)
        * [`v4.6.2`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#462---2026-07-15)

## materialize-monitoring Helm Chart v0.7.0

* CLO-153 Metric storage documentation; otlp fixes
    * [materialize-monitoring#155](https://github.com/MaterializeInc/materialize-monitoring/pull/155)
* CLO-152 Support splitting metrics into tiers
    * [materialize-monitoring#151](https://github.com/MaterializeInc/materialize-monitoring/pull/151)
* Drop renovate on legacy/; tune helm updates
    * [materialize-monitoring#135](https://github.com/MaterializeInc/materialize-monitoring/pull/135)
* Implement a Query Registry for reducing total metric set
    * [materialize-monitoring#125](https://github.com/MaterializeInc/materialize-monitoring/pull/125)
* Enable MZ podmonitors by default
    * [materialize-monitoring#116](https://github.com/MaterializeInc/materialize-monitoring/pull/116)
* CLO-152 Replace prometheus-style pipeline with otelcol for processing
    * [materialize-monitoring#115](https://github.com/MaterializeInc/materialize-monitoring/pull/115)
* CLO-152 add schema support for otelcol pipeline blocks
    * [materialize-monitoring#110](https://github.com/MaterializeInc/materialize-monitoring/pull/110)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
    * CLO-152 Support importance axis for extracted metrics
        * [materialize-monitoring#132](https://github.com/MaterializeInc/materialize-monitoring/pull/132)
* Included Pipelines @ v0.8.0..v0.9.0
* Included Prometheus Scrapers @ v0.3.0..v0.4.0
* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * Update Rust crate glob to v0.3.4
        * [materialize-monitoring#149](https://github.com/MaterializeInc/materialize-monitoring/pull/149)
    * Update Rust crate regex to v1.13.1
        * [materialize-monitoring#133](https://github.com/MaterializeInc/materialize-monitoring/pull/133)
    * Update Rust crate tokio to v1.52.4
        * [materialize-monitoring#131](https://github.com/MaterializeInc/materialize-monitoring/pull/131)
    * Port metric registry to rust
        * [materialize-monitoring#129](https://github.com/MaterializeInc/materialize-monitoring/pull/129)
    * Update Rust crate clap to v4.6.2
        * [materialize-monitoring#124](https://github.com/MaterializeInc/materialize-monitoring/pull/124)

## materialize-monitoring Helm Chart v0.6.0

* Allow configuring otlpExporter, googleCloudExporter, datadogExporter
    * [materialize-monitoring#106](https://github.com/MaterializeInc/materialize-monitoring/pull/106)

## materialize-monitoring Helm Chart v0.5.0

* CLO-112 Harden Long-Term storage in GCP
    * [materialize-monitoring#103](https://github.com/MaterializeInc/materialize-monitoring/pull/103)

## Pipelines v0.7.0

* Enable MZ podmonitors by default
    * [materialize-monitoring#116](https://github.com/MaterializeInc/materialize-monitoring/pull/116)
* CLO-152 Replace prometheus-style pipeline with otelcol for processing
    * [materialize-monitoring#115](https://github.com/MaterializeInc/materialize-monitoring/pull/115)

### Dependencies

* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * CLO-152 add schema support for otelcol pipeline blocks
        * [materialize-monitoring#110](https://github.com/MaterializeInc/materialize-monitoring/pull/110)

## mzmon-lib (shared library) v0.9.0

* DEP-188 Add node-exporter; support priorityClasses
    * [materialize-monitoring#196](https://github.com/MaterializeInc/materialize-monitoring/pull/196)
* Update dependency uv_build to >=0.12,<0.13
    * [materialize-monitoring#168](https://github.com/MaterializeInc/materialize-monitoring/pull/168)
* Update Rust crate jsonschema to 0.49.0
    * [materialize-monitoring#134](https://github.com/MaterializeInc/materialize-monitoring/pull/134)
* Update Rust crate glob to v0.3.4
    * [materialize-monitoring#149](https://github.com/MaterializeInc/materialize-monitoring/pull/149)
* CLO-152 Support splitting metrics into tiers
    * [materialize-monitoring#151](https://github.com/MaterializeInc/materialize-monitoring/pull/151)
* Update Rust crate regex to v1.13.1
    * [materialize-monitoring#133](https://github.com/MaterializeInc/materialize-monitoring/pull/133)
* CLO-152 Support importance axis for extracted metrics
    * [materialize-monitoring#132](https://github.com/MaterializeInc/materialize-monitoring/pull/132)
* Update Rust crate tokio to v1.52.4
    * [materialize-monitoring#131](https://github.com/MaterializeInc/materialize-monitoring/pull/131)
* Port metric registry to rust
    * [materialize-monitoring#129](https://github.com/MaterializeInc/materialize-monitoring/pull/129)
* Implement a Query Registry for reducing total metric set
    * [materialize-monitoring#125](https://github.com/MaterializeInc/materialize-monitoring/pull/125)
* Update Rust crate clap to v4.6.2
    * [materialize-monitoring#124](https://github.com/MaterializeInc/materialize-monitoring/pull/124)
* Enable MZ podmonitors by default
    * [materialize-monitoring#116](https://github.com/MaterializeInc/materialize-monitoring/pull/116)
* CLO-152 add schema support for otelcol pipeline blocks
    * [materialize-monitoring#110](https://github.com/MaterializeInc/materialize-monitoring/pull/110)

## Pipelines v0.6.0

* Implement alloy metrics pipelines
    * [materialize-monitoring#96](https://github.com/MaterializeInc/materialize-monitoring/pull/96)

### Dependencies

* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * Release mzmon-lib (shared library) v0.8.0
        * [materialize-monitoring#75](https://github.com/MaterializeInc/materialize-monitoring/pull/75)
    * Update Rust crate jsonschema to 0.47.0
        * [materialize-monitoring#98](https://github.com/MaterializeInc/materialize-monitoring/pull/98)
    * Update Rust crate jsonschema to v0.46.10
        * [materialize-monitoring#91](https://github.com/MaterializeInc/materialize-monitoring/pull/91)

## Pipelines v0.5.0

* Enable alloy pipelines in materialize-monitoring
    * [materialize-monitoring#89](https://github.com/MaterializeInc/materialize-monitoring/pull/89)
* Split loki.write out of main processing pipeline
    * [materialize-monitoring#81](https://github.com/MaterializeInc/materialize-monitoring/pull/81)

### Dependencies

* Included mzmon-lib (shared library) @ v0.7.0..v0.8.0

## Prometheus Scrapers v0.3.0

* Enable MZ podmonitors by default
    * [materialize-monitoring#116](https://github.com/MaterializeInc/materialize-monitoring/pull/116)
* Implement alloy metrics pipelines
    * [materialize-monitoring#96](https://github.com/MaterializeInc/materialize-monitoring/pull/96)

### Dependencies

* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * CLO-152 add schema support for otelcol pipeline blocks
        * [materialize-monitoring#110](https://github.com/MaterializeInc/materialize-monitoring/pull/110)
    * Release mzmon-lib (shared library) v0.8.0
        * [materialize-monitoring#75](https://github.com/MaterializeInc/materialize-monitoring/pull/75)
    * Update Rust crate jsonschema to 0.47.0
        * [materialize-monitoring#98](https://github.com/MaterializeInc/materialize-monitoring/pull/98)
    * Update Rust crate jsonschema to v0.46.10
        * [materialize-monitoring#91](https://github.com/MaterializeInc/materialize-monitoring/pull/91)
    * Enable alloy pipelines in materialize-monitoring
        * [materialize-monitoring#89](https://github.com/MaterializeInc/materialize-monitoring/pull/89)
    * Implement Gateway Pipeline for Logs
        * [materialize-monitoring#79](https://github.com/MaterializeInc/materialize-monitoring/pull/79)

## Container Images v0.2.0

* Update dependency grafana/alloy to v1.18.1
    * [materialize-monitoring#218](https://github.com/MaterializeInc/materialize-monitoring/pull/218)
* Update dependency grafana/alloy to v1.18.0
    * [materialize-monitoring#145](https://github.com/MaterializeInc/materialize-monitoring/pull/145)
* Update gcr.io/distroless/base-debian13 Docker digest to f4a335c
    * [materialize-monitoring#102](https://github.com/MaterializeInc/materialize-monitoring/pull/102)
* Update gcr.io/distroless/base-debian13 Docker digest to 7c4468d
    * [materialize-monitoring#85](https://github.com/MaterializeInc/materialize-monitoring/pull/85)
* Update dependency grafana/alloy to v1.17.1
    * [materialize-monitoring#77](https://github.com/MaterializeInc/materialize-monitoring/pull/77)

## mzmon-lib (shared library) v0.8.0

* Update Rust crate jsonschema to 0.47.0
    * [materialize-monitoring#98](https://github.com/MaterializeInc/materialize-monitoring/pull/98)
* Implement alloy metrics pipelines
    * [materialize-monitoring#96](https://github.com/MaterializeInc/materialize-monitoring/pull/96)
* Update Rust crate jsonschema to v0.46.10
    * [materialize-monitoring#91](https://github.com/MaterializeInc/materialize-monitoring/pull/91)
* Enable alloy pipelines in materialize-monitoring
    * [materialize-monitoring#89](https://github.com/MaterializeInc/materialize-monitoring/pull/89)
* Implement Gateway Pipeline for Logs
    * [materialize-monitoring#79](https://github.com/MaterializeInc/materialize-monitoring/pull/79)
* Update dependency grafana-foundation-sdk to v0.0.18
    * [materialize-monitoring#51](https://github.com/MaterializeInc/materialize-monitoring/pull/51)
* Update Rust crate reqwest to 0.13
    * [materialize-monitoring#61](https://github.com/MaterializeInc/materialize-monitoring/pull/61)

## materialize-monitoring Helm Chart v0.4.0

* Implement alloy metrics pipelines
    * [materialize-monitoring#96](https://github.com/MaterializeInc/materialize-monitoring/pull/96)
* Pin ghcr.io/materializeinc/mzmon-alloy Docker tag to c47e937
    * [materialize-monitoring#90](https://github.com/MaterializeInc/materialize-monitoring/pull/90)
* Enable alloy pipelines in materialize-monitoring
    * [materialize-monitoring#89](https://github.com/MaterializeInc/materialize-monitoring/pull/89)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
    * Update dependency grafana-foundation-sdk to v0.0.18
        * [materialize-monitoring#51](https://github.com/MaterializeInc/materialize-monitoring/pull/51)
* Included Pipelines @ v0.6.0..v0.7.0
    * Split loki.write out of main processing pipeline
        * [materialize-monitoring#81](https://github.com/MaterializeInc/materialize-monitoring/pull/81)
    * Implement Gateway Pipeline for Logs
        * [materialize-monitoring#79](https://github.com/MaterializeInc/materialize-monitoring/pull/79)
* Included Prometheus Scrapers @ v0.2.0..v0.3.0
    * MaterializeInc/jun/add-auth-to-compute-sql-endpoint
        * [materialize-monitoring#47](https://github.com/MaterializeInc/materialize-monitoring/pull/47)
* Included mzmon-lib (shared library) @ v0.8.0..v0.9.0
    * Release mzmon-lib (shared library) v0.8.0
        * [materialize-monitoring#75](https://github.com/MaterializeInc/materialize-monitoring/pull/75)
    * Update Rust crate jsonschema to 0.47.0
        * [materialize-monitoring#98](https://github.com/MaterializeInc/materialize-monitoring/pull/98)
    * Update Rust crate jsonschema to v0.46.10
        * [materialize-monitoring#91](https://github.com/MaterializeInc/materialize-monitoring/pull/91)
    * Update Rust crate reqwest to 0.13
        * [materialize-monitoring#61](https://github.com/MaterializeInc/materialize-monitoring/pull/61)
    * Release mzmon-lib (shared library) v0.7.0
        * [materialize-monitoring#28](https://github.com/MaterializeInc/materialize-monitoring/pull/28)
    * Update dependency pydantic-settings to v2.14.2 [SECURITY]
        * [materialize-monitoring#64](https://github.com/MaterializeInc/materialize-monitoring/pull/64)
    * Update python Docker tag to v3.14
        * [materialize-monitoring#59](https://github.com/MaterializeInc/materialize-monitoring/pull/59)
    * Update Rust crate jsonschema to v0.46.9
        * [materialize-monitoring#56](https://github.com/MaterializeInc/materialize-monitoring/pull/56)
    * Update Rust crate anyhow to v1.0.103
        * [materialize-monitoring#55](https://github.com/MaterializeInc/materialize-monitoring/pull/55)
    * Update Rust crate itertools to 0.15.0
        * [materialize-monitoring#60](https://github.com/MaterializeInc/materialize-monitoring/pull/60)

## Dashboards v0.12.0

* DEP-222 Port Materialize Environment Overview to rust sdk
    * [materialize-monitoring#285](https://github.com/MaterializeInc/materialize-monitoring/pull/285)
    * Dashboards have been rewritten under a different dashboard framework
        * Dashboard queries have adopted queries from our query registry
* DEP-222 Rust implementation of Grafana Dashboard framework
    * [materialize-monitoring#280](https://github.com/MaterializeInc/materialize-monitoring/pull/280)
* Provide Datadog queries in documentation
    * [materialize-monitoring#249](https://github.com/MaterializeInc/materialize-monitoring/pull/249)
* DEP-188 Add node-exporter; support priorityClasses
    * [materialize-monitoring#196](https://github.com/MaterializeInc/materialize-monitoring/pull/196)
* CLO-152 Support splitting metrics into tiers
    * [materialize-monitoring#151](https://github.com/MaterializeInc/materialize-monitoring/pull/151)
* CLO-152 Support importance axis for extracted metrics
    * [materialize-monitoring#132](https://github.com/MaterializeInc/materialize-monitoring/pull/132)
* Implement a Query Registry for reducing total metric set
    * [materialize-monitoring#125](https://github.com/MaterializeInc/materialize-monitoring/pull/125)
* Update dependency grafana-foundation-sdk to v0.0.18
    * [materialize-monitoring#51](https://github.com/MaterializeInc/materialize-monitoring/pull/51)
    * [`v0.0.18`](https://redirect.github.com/grafana/grafana-foundation-sdk/compare/v0.0.17...v0.0.18)
    * [`v0.0.17`](https://redirect.github.com/grafana/grafana-foundation-sdk/compare/v0.0.16...v0.0.17)
    * [`v0.0.16`](https://redirect.github.com/grafana/grafana-foundation-sdk/compare/v0.0.15...v0.0.16)
    * [`v0.0.15`](https://redirect.github.com/grafana/grafana-foundation-sdk/compare/v0.0.13...v0.0.15)
    * [`v0.0.13`](https://redirect.github.com/grafana/grafana-foundation-sdk/compare/v0.0.12...v0.0.13)
* Implement Loki with Production Configuration
    * [materialize-monitoring#48](https://github.com/MaterializeInc/materialize-monitoring/pull/48)
* Add annotations to distinguish dashboards; roadmapping
    * [materialize-monitoring#45](https://github.com/MaterializeInc/materialize-monitoring/pull/45)

### Dependencies

* Included mzmon-lib (shared library) @ v0.10.0..v0.11.0
    * Release mzmon-lib (shared library) v0.10.0
        * [materialize-monitoring#201](https://github.com/MaterializeInc/materialize-monitoring/pull/201)
    * DEP-222 Add generated grafana models
        * [materialize-monitoring#282](https://github.com/MaterializeInc/materialize-monitoring/pull/282)
    * DEP-238 Refresh vendored grafana foundation sdk schemas; keep updated
        * [materialize-monitoring#275](https://github.com/MaterializeInc/materialize-monitoring/pull/275)
    * DEP-127 Policy for deprecations and breaking changes
        * [materialize-monitoring#271](https://github.com/MaterializeInc/materialize-monitoring/pull/271)
    * DEP-237 Support additional release notes in changelogs
        * [materialize-monitoring#268](https://github.com/MaterializeInc/materialize-monitoring/pull/268)
    * Update Rust crate rustls-pki-types to v1.15.1
        * [materialize-monitoring#256](https://github.com/MaterializeInc/materialize-monitoring/pull/256)
    * DEP-195 Implement TLS across stack
        * [materialize-monitoring#254](https://github.com/MaterializeInc/materialize-monitoring/pull/254)
    * Update Rust crate jsonschema to v0.49.9
        * [materialize-monitoring#209](https://github.com/MaterializeInc/materialize-monitoring/pull/209)
        * [`v0.49.9`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0499---2026-08-09)
        * [`v0.49.8`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0498---2026-08-08)
        * [`v0.49.7`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0497---2026-08-07)
        * [`v0.49.6`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0496---2026-08-06)
        * [`v0.49.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0495---2026-08-05)
    * DEP-185 Add an E2E test suite
        * [materialize-monitoring#233](https://github.com/MaterializeInc/materialize-monitoring/pull/233)
    * Update Rust crate thiserror to v2.0.20
        * [materialize-monitoring#229](https://github.com/MaterializeInc/materialize-monitoring/pull/229)
        * [`v2.0.20`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.20)
    * DEP-187 Scrape cadvisor from kubelet instead of via daemonset
        * [materialize-monitoring#222](https://github.com/MaterializeInc/materialize-monitoring/pull/222)
    * Update Rust crate clap to v4.6.6
        * [materialize-monitoring#219](https://github.com/MaterializeInc/materialize-monitoring/pull/219)
        * [`v4.6.6`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#466---2026-08-06)
    * DEP-190 Provide separate sizing profiles for thanos
        * [materialize-monitoring#210](https://github.com/MaterializeInc/materialize-monitoring/pull/210)
    * Update Rust crate jsonschema to v0.49.4
        * [materialize-monitoring#206](https://github.com/MaterializeInc/materialize-monitoring/pull/206)
        * [`v0.49.4`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0494---2026-08-04)
    * Convert raw blocks into structured configs
        * [materialize-monitoring#203](https://github.com/MaterializeInc/materialize-monitoring/pull/203)
    * DEP-187 Collect cAdvisor metrics with Alloy
        * [materialize-monitoring#200](https://github.com/MaterializeInc/materialize-monitoring/pull/200)
    * Release mzmon-lib (shared library) v0.9.0
        * [materialize-monitoring#114](https://github.com/MaterializeInc/materialize-monitoring/pull/114)
    * Update Rust crate clap to v4.6.5
        * [materialize-monitoring#190](https://github.com/MaterializeInc/materialize-monitoring/pull/190)
        * [`v4.6.5`](https://redirect.github.com/clap-rs/clap/compare/clap_complete-v4.6.4...clap_complete-v4.6.5)
    * Update dependency uv_build to >=0.12,<0.13
        * [materialize-monitoring#168](https://github.com/MaterializeInc/materialize-monitoring/pull/168)
        * [`v0.12.0`](https://redirect.github.com/astral-sh/uv/blob/HEAD/CHANGELOG.md#0120)
    * Update Rust crate jsonschema to 0.49.0
        * [materialize-monitoring#134](https://github.com/MaterializeInc/materialize-monitoring/pull/134)
        * [`v0.49.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0492---2026-07-28)
        * [`v0.49.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0491---2026-07-25)
        * [`v0.49.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0490---2026-07-25)
        * [`v0.48.5`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0485---2026-07-22)
        * [`v0.48.2`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0482---2026-07-21)
        * [`v0.48.1`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0481---2026-07-17)
        * [`v0.48.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0480---2026-07-16)
    * Update Rust crate glob to v0.3.4
        * [materialize-monitoring#149](https://github.com/MaterializeInc/materialize-monitoring/pull/149)
        * [`v0.3.4`](https://redirect.github.com/rust-lang/glob/blob/HEAD/CHANGELOG.md#034---2026-07-21)
    * Update Rust crate tokio to v1.53.1
        * [materialize-monitoring#147](https://github.com/MaterializeInc/materialize-monitoring/pull/147)
        * [`v1.53.1`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.1): Tokio v1.53.1
    * Update Rust crate clap to v4.6.4
        * [materialize-monitoring#146](https://github.com/MaterializeInc/materialize-monitoring/pull/146)
        * [`v4.6.4`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#464---2026-07-21)
        * [`v4.6.3`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#463---2026-07-20)
    * Update Rust crate thiserror to v2.0.19
        * [materialize-monitoring#143](https://github.com/MaterializeInc/materialize-monitoring/pull/143)
        * [`v2.0.19`](https://redirect.github.com/dtolnay/thiserror/releases/tag/2.0.19)
    * Update Rust crate tokio to v1.53.0
        * [materialize-monitoring#139](https://github.com/MaterializeInc/materialize-monitoring/pull/139)
        * [`v1.53.0`](https://redirect.github.com/tokio-rs/tokio/releases/tag/tokio-1.53.0): Tokio v1.53.0
    * Update Rust crate serde to v1.0.229
        * [materialize-monitoring#142](https://github.com/MaterializeInc/materialize-monitoring/pull/142)
        * [`v1.0.229`](https://redirect.github.com/serde-rs/serde/releases/tag/v1.0.229)
    * Update Rust crate anyhow to v1.0.104
        * [materialize-monitoring#141](https://github.com/MaterializeInc/materialize-monitoring/pull/141)
        * [`v1.0.104`](https://redirect.github.com/dtolnay/anyhow/releases/tag/1.0.104)
    * Update Rust crate serde_json to v1.0.151
        * [materialize-monitoring#144](https://github.com/MaterializeInc/materialize-monitoring/pull/144)
        * [`v1.0.151`](https://redirect.github.com/serde-rs/json/releases/tag/v1.0.151)
    * Update Rust crate regex to v1.13.1
        * [materialize-monitoring#133](https://github.com/MaterializeInc/materialize-monitoring/pull/133)
        * [`v1.13.1`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1131-2026-07-15)
        * [`v1.13.0`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1130-2026-07-09)
        * [`v1.12.4`](https://redirect.github.com/rust-lang/regex/blob/HEAD/CHANGELOG.md#1124-2025-06-09)
    * Update Rust crate tokio to v1.52.4
        * [materialize-monitoring#131](https://github.com/MaterializeInc/materialize-monitoring/pull/131)
    * Port metric registry to rust
        * [materialize-monitoring#129](https://github.com/MaterializeInc/materialize-monitoring/pull/129)
    * Update Rust crate clap to v4.6.2
        * [materialize-monitoring#124](https://github.com/MaterializeInc/materialize-monitoring/pull/124)
        * [`v4.6.2`](https://redirect.github.com/clap-rs/clap/blob/HEAD/CHANGELOG.md#462---2026-07-15)
    * Enable MZ podmonitors by default
        * [materialize-monitoring#116](https://github.com/MaterializeInc/materialize-monitoring/pull/116)
    * CLO-152 add schema support for otelcol pipeline blocks
        * [materialize-monitoring#110](https://github.com/MaterializeInc/materialize-monitoring/pull/110)
    * Release mzmon-lib (shared library) v0.8.0
        * [materialize-monitoring#75](https://github.com/MaterializeInc/materialize-monitoring/pull/75)
    * Update Rust crate jsonschema to 0.47.0
        * [materialize-monitoring#98](https://github.com/MaterializeInc/materialize-monitoring/pull/98)
        * [`v0.47.0`](https://redirect.github.com/Stranger6667/jsonschema/blob/HEAD/CHANGELOG.md#0470---2026-07-08)
    * Implement alloy metrics pipelines
        * [materialize-monitoring#96](https://github.com/MaterializeInc/materialize-monitoring/pull/96)
    * Update Rust crate jsonschema to v0.46.10
        * [materialize-monitoring#91](https://github.com/MaterializeInc/materialize-monitoring/pull/91)
    * Enable alloy pipelines in materialize-monitoring
        * [materialize-monitoring#89](https://github.com/MaterializeInc/materialize-monitoring/pull/89)
    * Implement Gateway Pipeline for Logs
        * [materialize-monitoring#79](https://github.com/MaterializeInc/materialize-monitoring/pull/79)
    * Update Rust crate reqwest to 0.13
        * [materialize-monitoring#61](https://github.com/MaterializeInc/materialize-monitoring/pull/61)
    * Release mzmon-lib (shared library) v0.7.0
        * [materialize-monitoring#28](https://github.com/MaterializeInc/materialize-monitoring/pull/28)
    * Update dependency pydantic-settings to v2.14.2 [SECURITY]
        * [materialize-monitoring#64](https://github.com/MaterializeInc/materialize-monitoring/pull/64)
        * [`v2.14.2`](https://redirect.github.com/pydantic/pydantic-settings/compare/v2.14.1...v2.14.2)
        * [`v2.14.1`](https://redirect.github.com/pydantic/pydantic-settings/releases/tag/v2.14.1)
    * Update python Docker tag to v3.14
        * [materialize-monitoring#59](https://github.com/MaterializeInc/materialize-monitoring/pull/59)
    * Update Rust crate jsonschema to v0.46.9
        * [materialize-monitoring#56](https://github.com/MaterializeInc/materialize-monitoring/pull/56)
    * Update Rust crate anyhow to v1.0.103
        * [materialize-monitoring#55](https://github.com/MaterializeInc/materialize-monitoring/pull/55)
    * Update Rust crate itertools to 0.15.0
        * [materialize-monitoring#60](https://github.com/MaterializeInc/materialize-monitoring/pull/60)
    * MaterializeInc/jun/add-auth-to-compute-sql-endpoint
        * [materialize-monitoring#47](https://github.com/MaterializeInc/materialize-monitoring/pull/47)

## Dashboards v0.11.0

* Support optimizing for clouds; add GCP specific variation
    * [materialize-monitoring#43](https://github.com/MaterializeInc/materialize-monitoring/pull/43)

### Dependencies

* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0

## Prometheus Scrapers v0.2.0

* MaterializeInc/jun/add-auth-to-compute-sql-endpoint
    * [materialize-monitoring#47](https://github.com/MaterializeInc/materialize-monitoring/pull/47)

### Dependencies

* Included mzmon-lib (shared library) @ v0.7.0..v0.8.0
    * Update dependency grafana-foundation-sdk to v0.0.18
        * [materialize-monitoring#51](https://github.com/MaterializeInc/materialize-monitoring/pull/51)
    * Update Rust crate reqwest to 0.13
        * [materialize-monitoring#61](https://github.com/MaterializeInc/materialize-monitoring/pull/61)
    * Release mzmon-lib (shared library) v0.7.0
        * [materialize-monitoring#28](https://github.com/MaterializeInc/materialize-monitoring/pull/28)
    * Update dependency pydantic-settings to v2.14.2 [SECURITY]
        * [materialize-monitoring#64](https://github.com/MaterializeInc/materialize-monitoring/pull/64)
    * Update python Docker tag to v3.14
        * [materialize-monitoring#59](https://github.com/MaterializeInc/materialize-monitoring/pull/59)
    * Update Rust crate jsonschema to v0.46.9
        * [materialize-monitoring#56](https://github.com/MaterializeInc/materialize-monitoring/pull/56)
    * Update Rust crate anyhow to v1.0.103
        * [materialize-monitoring#55](https://github.com/MaterializeInc/materialize-monitoring/pull/55)
    * Update Rust crate itertools to 0.15.0
        * [materialize-monitoring#60](https://github.com/MaterializeInc/materialize-monitoring/pull/60)
    * Add annotations to distinguish dashboards; roadmapping
        * [materialize-monitoring#45](https://github.com/MaterializeInc/materialize-monitoring/pull/45)
    * Release Dashboards v0.11.0
        * [materialize-monitoring#44](https://github.com/MaterializeInc/materialize-monitoring/pull/44)
    * Support optimizing for clouds; add GCP specific variation
        * [materialize-monitoring#43](https://github.com/MaterializeInc/materialize-monitoring/pull/43)
    * Release Dashboards v0.10.0
        * [materialize-monitoring#36](https://github.com/MaterializeInc/materialize-monitoring/pull/36)
    * Update PR description on bump updates
        * [materialize-monitoring#42](https://github.com/MaterializeInc/materialize-monitoring/pull/42)
    * Improvements to better support GCP/GKE/GMP Dashboards/Datasources
        * [materialize-monitoring#40](https://github.com/MaterializeInc/materialize-monitoring/pull/40)

## materialize-monitoring Optional CRDs v0.3.0

* Move grafana-operator CRDs into the materialize-monitoring-crds chart
    * [materialize-monitoring#161](https://github.com/MaterializeInc/materialize-monitoring/pull/161)

## Container Images v0.1.1

* Update debian Docker tag to trixie-20260623
    * [materialize-monitoring#73](https://github.com/MaterializeInc/materialize-monitoring/pull/73)
* Create distroless images for alloy
    * [materialize-monitoring#72](https://github.com/MaterializeInc/materialize-monitoring/pull/72)

## Container Images v0.1.0

* Bootstrapped

## Dashboards v0.10.0

* Improvements to better support GCP/GKE/GMP Dashboards/Datasources
    * [materialize-monitoring#40](https://github.com/MaterializeInc/materialize-monitoring/pull/40)

### Dependencies

* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0
    * Update PR description on bump updates
        * [materialize-monitoring#42](https://github.com/MaterializeInc/materialize-monitoring/pull/42)
    * Attach explicit pod labels to scrapers in GCP
        * [materialize-monitoring#39](https://github.com/MaterializeInc/materialize-monitoring/pull/39)
    * Generate PodMonitoring resources for GCP
        * [materialize-monitoring#38](https://github.com/MaterializeInc/materialize-monitoring/pull/38)
    * Upgrade to rust 1.96
        * [materialize-monitoring#37](https://github.com/MaterializeInc/materialize-monitoring/pull/37)
    * Expose classic scrapeconfigs
        * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)

## Prometheus Scrapers v0.1.1

* Attach explicit pod labels to scrapers in GCP
    * [materialize-monitoring#39](https://github.com/MaterializeInc/materialize-monitoring/pull/39)
* Expose classic scrapeconfigs
    * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)
* Add PodMonitors for prometheus.operator
    * [materialize-monitoring#31](https://github.com/MaterializeInc/materialize-monitoring/pull/31)

### Dependencies

* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0
    * Generate PodMonitoring resources for GCP
        * [materialize-monitoring#38](https://github.com/MaterializeInc/materialize-monitoring/pull/38)
    * Upgrade to rust 1.96
        * [materialize-monitoring#37](https://github.com/MaterializeInc/materialize-monitoring/pull/37)
    * Release Dashboards v0.9.0
        * [materialize-monitoring#30](https://github.com/MaterializeInc/materialize-monitoring/pull/30)
    * Only upload artifacts while in a draft state
        * [materialize-monitoring#29](https://github.com/MaterializeInc/materialize-monitoring/pull/29)
    * Release Dashboards v0.8.0
        * [materialize-monitoring#18](https://github.com/MaterializeInc/materialize-monitoring/pull/18)
    * Release mzmon-lib (shared library) v0.6.0
        * [materialize-monitoring#20](https://github.com/MaterializeInc/materialize-monitoring/pull/20)
    * Include artifacts when creating github releases
        * [materialize-monitoring#26](https://github.com/MaterializeInc/materialize-monitoring/pull/26)
    * Support generating a release when version bump PRs are merged
        * [materialize-monitoring#25](https://github.com/MaterializeInc/materialize-monitoring/pull/25)
    * Support auto-formatting based on labels
        * [materialize-monitoring#22](https://github.com/MaterializeInc/materialize-monitoring/pull/22)
    * Generated automated versioning PRs
        * [materialize-monitoring#21](https://github.com/MaterializeInc/materialize-monitoring/pull/21)
    * Monitoring Roadmap and Version/Changelog Management
        * [materialize-monitoring#16](https://github.com/MaterializeInc/materialize-monitoring/pull/16)

## Prometheus Scrapers v0.1.0

* Bootstrapped

## Dashboards v0.9.0

### Dependencies

* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0
    * Only upload artifacts while in a draft state
        * [materialize-monitoring#29](https://github.com/MaterializeInc/materialize-monitoring/pull/29)

## mzmon-lib (shared library) v0.7.0

* Update dependency pydantic-settings to v2.14.2 [SECURITY]
    * [materialize-monitoring#64](https://github.com/MaterializeInc/materialize-monitoring/pull/64)
* Update python Docker tag to v3.14
    * [materialize-monitoring#59](https://github.com/MaterializeInc/materialize-monitoring/pull/59)
* Update Rust crate jsonschema to v0.46.9
    * [materialize-monitoring#56](https://github.com/MaterializeInc/materialize-monitoring/pull/56)
* Update Rust crate anyhow to v1.0.103
    * [materialize-monitoring#55](https://github.com/MaterializeInc/materialize-monitoring/pull/55)
* Update Rust crate itertools to 0.15.0
    * [materialize-monitoring#60](https://github.com/MaterializeInc/materialize-monitoring/pull/60)
* MaterializeInc/jun/add-auth-to-compute-sql-endpoint
    * [materialize-monitoring#47](https://github.com/MaterializeInc/materialize-monitoring/pull/47)
* Add annotations to distinguish dashboards; roadmapping
    * [materialize-monitoring#45](https://github.com/MaterializeInc/materialize-monitoring/pull/45)
* Release Dashboards v0.11.0
    * [materialize-monitoring#44](https://github.com/MaterializeInc/materialize-monitoring/pull/44)
* Support optimizing for clouds; add GCP specific variation
    * [materialize-monitoring#43](https://github.com/MaterializeInc/materialize-monitoring/pull/43)
* Release Dashboards v0.10.0
    * [materialize-monitoring#36](https://github.com/MaterializeInc/materialize-monitoring/pull/36)
* Update PR description on bump updates
    * [materialize-monitoring#42](https://github.com/MaterializeInc/materialize-monitoring/pull/42)
* Improvements to better support GCP/GKE/GMP Dashboards/Datasources
    * [materialize-monitoring#40](https://github.com/MaterializeInc/materialize-monitoring/pull/40)
* Attach explicit pod labels to scrapers in GCP
    * [materialize-monitoring#39](https://github.com/MaterializeInc/materialize-monitoring/pull/39)
* Generate PodMonitoring resources for GCP
    * [materialize-monitoring#38](https://github.com/MaterializeInc/materialize-monitoring/pull/38)
* Upgrade to rust 1.96
    * [materialize-monitoring#37](https://github.com/MaterializeInc/materialize-monitoring/pull/37)
* Expose classic scrapeconfigs
    * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)
* Release Dashboards v0.9.0
    * [materialize-monitoring#30](https://github.com/MaterializeInc/materialize-monitoring/pull/30)
* Only upload artifacts while in a draft state
    * [materialize-monitoring#29](https://github.com/MaterializeInc/materialize-monitoring/pull/29)
* Release Dashboards v0.8.0
    * [materialize-monitoring#18](https://github.com/MaterializeInc/materialize-monitoring/pull/18)

## Pipelines v0.4.0

* Implement Gateway Pipeline for Logs
    * [materialize-monitoring#79](https://github.com/MaterializeInc/materialize-monitoring/pull/79)

### Dependencies

* Included mzmon-lib (shared library) @ v0.7.0..v0.8.0
    * Update dependency grafana-foundation-sdk to v0.0.18
        * [materialize-monitoring#51](https://github.com/MaterializeInc/materialize-monitoring/pull/51)
    * Update Rust crate reqwest to 0.13
        * [materialize-monitoring#61](https://github.com/MaterializeInc/materialize-monitoring/pull/61)
    * Release mzmon-lib (shared library) v0.7.0
        * [materialize-monitoring#28](https://github.com/MaterializeInc/materialize-monitoring/pull/28)
    * Update dependency pydantic-settings to v2.14.2 [SECURITY]
        * [materialize-monitoring#64](https://github.com/MaterializeInc/materialize-monitoring/pull/64)
    * Update python Docker tag to v3.14
        * [materialize-monitoring#59](https://github.com/MaterializeInc/materialize-monitoring/pull/59)
    * Update Rust crate jsonschema to v0.46.9
        * [materialize-monitoring#56](https://github.com/MaterializeInc/materialize-monitoring/pull/56)
    * Update Rust crate anyhow to v1.0.103
        * [materialize-monitoring#55](https://github.com/MaterializeInc/materialize-monitoring/pull/55)
    * Update Rust crate itertools to 0.15.0
        * [materialize-monitoring#60](https://github.com/MaterializeInc/materialize-monitoring/pull/60)
    * MaterializeInc/jun/add-auth-to-compute-sql-endpoint
        * [materialize-monitoring#47](https://github.com/MaterializeInc/materialize-monitoring/pull/47)
    * Add annotations to distinguish dashboards; roadmapping
        * [materialize-monitoring#45](https://github.com/MaterializeInc/materialize-monitoring/pull/45)
    * Release Dashboards v0.11.0
        * [materialize-monitoring#44](https://github.com/MaterializeInc/materialize-monitoring/pull/44)
    * Support optimizing for clouds; add GCP specific variation
        * [materialize-monitoring#43](https://github.com/MaterializeInc/materialize-monitoring/pull/43)
    * Release Dashboards v0.10.0
        * [materialize-monitoring#36](https://github.com/MaterializeInc/materialize-monitoring/pull/36)
    * Update PR description on bump updates
        * [materialize-monitoring#42](https://github.com/MaterializeInc/materialize-monitoring/pull/42)
    * Improvements to better support GCP/GKE/GMP Dashboards/Datasources
        * [materialize-monitoring#40](https://github.com/MaterializeInc/materialize-monitoring/pull/40)
    * Attach explicit pod labels to scrapers in GCP
        * [materialize-monitoring#39](https://github.com/MaterializeInc/materialize-monitoring/pull/39)
    * Generate PodMonitoring resources for GCP
        * [materialize-monitoring#38](https://github.com/MaterializeInc/materialize-monitoring/pull/38)
    * Upgrade to rust 1.96
        * [materialize-monitoring#37](https://github.com/MaterializeInc/materialize-monitoring/pull/37)
    * Expose classic scrapeconfigs
        * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)
    * Release Dashboards v0.9.0
        * [materialize-monitoring#30](https://github.com/MaterializeInc/materialize-monitoring/pull/30)
    * Only upload artifacts while in a draft state
        * [materialize-monitoring#29](https://github.com/MaterializeInc/materialize-monitoring/pull/29)
    * Release Dashboards v0.8.0
        * [materialize-monitoring#18](https://github.com/MaterializeInc/materialize-monitoring/pull/18)
    * Release mzmon-lib (shared library) v0.6.0
        * [materialize-monitoring#20](https://github.com/MaterializeInc/materialize-monitoring/pull/20)
    * Include artifacts when creating github releases
        * [materialize-monitoring#26](https://github.com/MaterializeInc/materialize-monitoring/pull/26)

## materialize-monitoring Helm Chart v0.3.0

* Implement Loki with Production Configuration
    * [materialize-monitoring#48](https://github.com/MaterializeInc/materialize-monitoring/pull/48)
* Expose classic scrapeconfigs
    * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)
* Release materialize-monitoring Helm Chart v0.3.0
    * [materialize-monitoring#17](https://github.com/MaterializeInc/materialize-monitoring/pull/17)
* Monitoring Roadmap and Version/Changelog Management
    * [materialize-monitoring#16](https://github.com/MaterializeInc/materialize-monitoring/pull/16)

### Dependencies

* Included Dashboards @ v0.11.0..v0.12.0
    * Add annotations to distinguish dashboards; roadmapping
        * [materialize-monitoring#45](https://github.com/MaterializeInc/materialize-monitoring/pull/45)
    * Release Dashboards v0.11.0
        * [materialize-monitoring#44](https://github.com/MaterializeInc/materialize-monitoring/pull/44)
    * Support optimizing for clouds; add GCP specific variation
        * [materialize-monitoring#43](https://github.com/MaterializeInc/materialize-monitoring/pull/43)
    * Release Dashboards v0.10.0
        * [materialize-monitoring#36](https://github.com/MaterializeInc/materialize-monitoring/pull/36)
    * Improvements to better support GCP/GKE/GMP Dashboards/Datasources
        * [materialize-monitoring#40](https://github.com/MaterializeInc/materialize-monitoring/pull/40)
    * Release Dashboards v0.9.0
        * [materialize-monitoring#30](https://github.com/MaterializeInc/materialize-monitoring/pull/30)
    * Release Dashboards v0.8.0
        * [materialize-monitoring#18](https://github.com/MaterializeInc/materialize-monitoring/pull/18)
    * Use global_id to not run into errors on right join
        * [materialize-monitoring#24](https://github.com/MaterializeInc/materialize-monitoring/pull/24)
    * Coalesce object names into dashboards
        * [materialize-monitoring#23](https://github.com/MaterializeInc/materialize-monitoring/pull/23)
* Included Pipelines @ v0.3.0..v0.4.0
* Included Prometheus Scrapers @ v0.1.1..v0.2.0
    * Attach explicit pod labels to scrapers in GCP
        * [materialize-monitoring#39](https://github.com/MaterializeInc/materialize-monitoring/pull/39)
    * Add PodMonitors for prometheus.operator
        * [materialize-monitoring#31](https://github.com/MaterializeInc/materialize-monitoring/pull/31)
* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0
    * Update PR description on bump updates
        * [materialize-monitoring#42](https://github.com/MaterializeInc/materialize-monitoring/pull/42)
    * Generate PodMonitoring resources for GCP
        * [materialize-monitoring#38](https://github.com/MaterializeInc/materialize-monitoring/pull/38)
    * Upgrade to rust 1.96
        * [materialize-monitoring#37](https://github.com/MaterializeInc/materialize-monitoring/pull/37)
    * Only upload artifacts while in a draft state
        * [materialize-monitoring#29](https://github.com/MaterializeInc/materialize-monitoring/pull/29)
    * Release mzmon-lib (shared library) v0.6.0
        * [materialize-monitoring#20](https://github.com/MaterializeInc/materialize-monitoring/pull/20)
    * Include artifacts when creating github releases
        * [materialize-monitoring#26](https://github.com/MaterializeInc/materialize-monitoring/pull/26)
    * Support generating a release when version bump PRs are merged
        * [materialize-monitoring#25](https://github.com/MaterializeInc/materialize-monitoring/pull/25)
    * Support auto-formatting based on labels
        * [materialize-monitoring#22](https://github.com/MaterializeInc/materialize-monitoring/pull/22)
    * Generated automated versioning PRs
        * [materialize-monitoring#21](https://github.com/MaterializeInc/materialize-monitoring/pull/21)

## materialize-monitoring Optional CRDs v0.2.0

* Expose classic scrapeconfigs
    * [materialize-monitoring#34](https://github.com/MaterializeInc/materialize-monitoring/pull/34)

## Dashboards v0.8.0

* Use global_id to not run into errors on right join
    * [materialize-monitoring#24](https://github.com/MaterializeInc/materialize-monitoring/pull/24)
* Coalesce object names into dashboards
    * [materialize-monitoring#23](https://github.com/MaterializeInc/materialize-monitoring/pull/23)
* Monitoring Roadmap and Version/Changelog Management
    * [materialize-monitoring#16](https://github.com/MaterializeInc/materialize-monitoring/pull/16)

### Dependencies

* Included mzmon-lib (shared library) @ v0.6.0..v0.7.0
    * Release mzmon-lib (shared library) v0.6.0
        * [materialize-monitoring#20](https://github.com/MaterializeInc/materialize-monitoring/pull/20)
    * Include artifacts when creating github releases
        * [materialize-monitoring#26](https://github.com/MaterializeInc/materialize-monitoring/pull/26)
    * Support generating a release when version bump PRs are merged
        * [materialize-monitoring#25](https://github.com/MaterializeInc/materialize-monitoring/pull/25)
    * Support auto-formatting based on labels
        * [materialize-monitoring#22](https://github.com/MaterializeInc/materialize-monitoring/pull/22)
    * Generated automated versioning PRs
        * [materialize-monitoring#21](https://github.com/MaterializeInc/materialize-monitoring/pull/21)

## Pipelines v0.3.0

### Dependencies

* Included mzmon-lib (shared library) @ v0.5.0..v0.6.0
    * Support generating a release when version bump PRs are merged
        * [materialize-monitoring#25](https://github.com/MaterializeInc/materialize-monitoring/pull/25)
    * Support auto-formatting based on labels
        * [materialize-monitoring#22](https://github.com/MaterializeInc/materialize-monitoring/pull/22)
    * Generated automated versioning PRs
        * [materialize-monitoring#21](https://github.com/MaterializeInc/materialize-monitoring/pull/21)
    * Monitoring Roadmap and Version/Changelog Management
        * [materialize-monitoring#16](https://github.com/MaterializeInc/materialize-monitoring/pull/16)

## mzmon-lib (shared library) v0.6.0

* Include artifacts when creating github releases
    * [materialize-monitoring#26](https://github.com/MaterializeInc/materialize-monitoring/pull/26)
* Support generating a release when version bump PRs are merged
    * [materialize-monitoring#25](https://github.com/MaterializeInc/materialize-monitoring/pull/25)
* Support auto-formatting based on labels
    * [materialize-monitoring#22](https://github.com/MaterializeInc/materialize-monitoring/pull/22)
* Generated automated versioning PRs
    * [materialize-monitoring#21](https://github.com/MaterializeInc/materialize-monitoring/pull/21)
* Monitoring Roadmap and Version/Changelog Management
    * [materialize-monitoring#16](https://github.com/MaterializeInc/materialize-monitoring/pull/16)

## materialize-monitoring Helm Chart v0.2.0

### Dependencies

* Included Dashboards @ v0.6.0..v0.7.0
    * Fix cloud compatibility with Environment Monitoring dashboards
        * [materialize-monitoring#15](https://github.com/MaterializeInc/materialize-monitoring/pull/15)
    * Update for self-managed workloads
        * [materialize-monitoring#14](https://github.com/MaterializeInc/materialize-monitoring/pull/14)
* Included Pipelines @ v0.1.0..v0.2.0
    * Generate agent logging pipeline
        * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)
    * Alloy Pipeline Generation
        * [materialize-monitoring#11](https://github.com/MaterializeInc/materialize-monitoring/pull/11)
* Included mzmon-lib (shared library) @ v0.4.0..v0.5.0
    * Implement capsules and targets for alloy pipelines
        * [materialize-monitoring#12](https://github.com/MaterializeInc/materialize-monitoring/pull/12)

## Dashboards v0.7.0

* Fix cloud compatibility with Environment Monitoring dashboards
    * [materialize-monitoring#15](https://github.com/MaterializeInc/materialize-monitoring/pull/15)
* Update for self-managed workloads
    * [materialize-monitoring#14](https://github.com/MaterializeInc/materialize-monitoring/pull/14)

### Dependencies

* Included mzmon-lib (shared library) @ v0.4.0..v0.5.0
    * Generate agent logging pipeline
        * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)
    * Implement capsules and targets for alloy pipelines
        * [materialize-monitoring#12](https://github.com/MaterializeInc/materialize-monitoring/pull/12)
    * Alloy Pipeline Generation
        * [materialize-monitoring#11](https://github.com/MaterializeInc/materialize-monitoring/pull/11)

## Pipelines v0.2.0

* Generate agent logging pipeline
    * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)
* Alloy Pipeline Generation
    * [materialize-monitoring#11](https://github.com/MaterializeInc/materialize-monitoring/pull/11)

### Dependencies

* Included mzmon-lib (shared library) @ v0.4.0..v0.5.0
    * Implement capsules and targets for alloy pipelines
        * [materialize-monitoring#12](https://github.com/MaterializeInc/materialize-monitoring/pull/12)

## mzmon-lib (shared library) v0.5.0

* Generate agent logging pipeline
    * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)
* Implement capsules and targets for alloy pipelines
    * [materialize-monitoring#12](https://github.com/MaterializeInc/materialize-monitoring/pull/12)
* Alloy Pipeline Generation
    * [materialize-monitoring#11](https://github.com/MaterializeInc/materialize-monitoring/pull/11)

## Dashboards v0.6.0

* Fix cloud compatibility with Environment Monitoring dashboards
    * [materialize-monitoring#15](https://github.com/MaterializeInc/materialize-monitoring/pull/15)
* Update for self-managed workloads
    * [materialize-monitoring#14](https://github.com/MaterializeInc/materialize-monitoring/pull/14)

## Pipelines v0.1.0

* Generate agent logging pipeline
    * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)

## mzmon-lib (shared library) v0.4.0

* Generate agent logging pipeline
    * [materialize-monitoring#13](https://github.com/MaterializeInc/materialize-monitoring/pull/13)
* Implement capsules and targets for alloy pipelines
    * [materialize-monitoring#12](https://github.com/MaterializeInc/materialize-monitoring/pull/12)
* Alloy Pipeline Generation
    * [materialize-monitoring#11](https://github.com/MaterializeInc/materialize-monitoring/pull/11)

## materialize-monitoring Helm Chart v0.1.0

* Linting in CI and with pre-commit; Contributing
    * [materialize-monitoring#10](https://github.com/MaterializeInc/materialize-monitoring/pull/10)
* Provide helm reference documentation for materialize-monitoring
    * [materialize-monitoring#9](https://github.com/MaterializeInc/materialize-monitoring/pull/9)
* Add table of grafana dashboards that can be downloaded
    * [materialize-monitoring#7](https://github.com/MaterializeInc/materialize-monitoring/pull/7)
* WIP Monitoring charts for self managed
    * [materialize-monitoring#6](https://github.com/MaterializeInc/materialize-monitoring/pull/6)
* Update contributor documentation around dashboards
    * [materialize-monitoring#5](https://github.com/MaterializeInc/materialize-monitoring/pull/5)

## materialize-monitoring Optional CRDs v0.1.0

* Linting in CI and with pre-commit; Contributing
    * [materialize-monitoring#10](https://github.com/MaterializeInc/materialize-monitoring/pull/10)

## mzmon-lib (shared library) v0.3.0

* Linting in CI and with pre-commit; Contributing
    * [materialize-monitoring#10](https://github.com/MaterializeInc/materialize-monitoring/pull/10)
* Add table of grafana dashboards that can be downloaded
    * [materialize-monitoring#7](https://github.com/MaterializeInc/materialize-monitoring/pull/7)
* WIP Monitoring charts for self managed
    * [materialize-monitoring#6](https://github.com/MaterializeInc/materialize-monitoring/pull/6)

## Dashboards v0.5.0

* Add table of grafana dashboards that can be downloaded
    * [materialize-monitoring#7](https://github.com/MaterializeInc/materialize-monitoring/pull/7)
* WIP Monitoring charts for self managed
    * [materialize-monitoring#6](https://github.com/MaterializeInc/materialize-monitoring/pull/6)
* Update contributor documentation around dashboards
    * [materialize-monitoring#5](https://github.com/MaterializeInc/materialize-monitoring/pull/5)
