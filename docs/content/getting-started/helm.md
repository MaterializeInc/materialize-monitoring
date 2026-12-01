---
title: "Helm"
weight: 40
---

# Installing via Helm

If you are not using the terraform module to install `materialize-monitoring`, you can use the provided Helm charts to install the monitoring stack in your Kubernetes cluster.

For a short-lived install to troubleshoot a cluster, see [Ad-hoc install](../adhoc/) instead.

> [!INFO]
>  The [Terraform modules](../terraform/) are the recommended path: they create the buckets and workload-identity bindings, derive every backend key from one `object_storage` object, and roll Alloy when its config changes.
>
>  The charts are the full-fidelity surface — everything Terraform does is a layer over them — so reach for Helm when you need a setting the modules do not model, or when Terraform is not how you deploy.
>
>  What you take on by installing directly is the `[consumer]` half of the [shared responsibility model](../../operating/production-best-practices/checklist/#shared-responsibility-model): cloud resources, secrets, version pinning, and the Alloy rollout below.

## Dependency: Installing CRDs

`materialize-monitoring` relies on several Custom Resource Definitions (CRDs) to function properly.

A second `materialize-monitoring-crds` Helm chart is provided to install these CRDs separately from the main `materialize-monitoring` chart, which is recommended to manage the lifecycle of these CRDs separately from the main chart.

Install it first, then install `materialize-monitoring` with `--skip-crds`:

```bash
helm install mzmon-crds oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring-crds --namespace monitoring
```

The bundled Grafana Operator ships its own copy of the Grafana CRDs and offers no way to opt out of them, so without `--skip-crds` a fresh install of the main chart would create them behind the CRDs chart's back.
See [Dependencies](../dependencies) for the full list of CRDs.

## Dependency: Setting Up Storage

You will likely need to set up storage for your metrics and logs before you can start using `materialize-monitoring`.
The specific steps for setting up storage will depend on your environment and the storage solution you choose.

If you are using both external metric storage and external log storage,
you will not need an object storage bucket.

Two buckets (or containers) are the norm, one per backend — Loki and Thanos want different lifecycle rules, and per-bucket IAM keeps each backend out of the other's data.

### Cloud Managed Kubernetes Service (AWS EKS, Google Cloud GKE, Azure AKS, etc.)

Grant access through **workload identity** rather than static keys. The binding is per-cloud and documented step by step, including the trust-policy subjects that must match the chart's rendered ServiceAccount names:

- [Logs & Events > Storing](../../logs-and-events/storing/#granting-object-storage-access-workload-identity) — IRSA, GKE Workload Identity, and Entra Workload ID, in tabs
- [Metrics > Storing](../../metrics/storing/#authentication) — the same three for Thanos

Then name the backend in your values. **This is the step that most often goes wrong**: the chart's defaults are S3-shaped, so any other backend has to be named in three load-bearing places and none of them fails softly — the client is chosen by name and validated against a config that was never populated, so the component crash-loops. See [Selecting the backend](../../logs-and-events/storing/#selecting-the-backend).

The example profiles do all of it correctly and are the shortest path:

| Profile | Backend |
|---|---|
| `profiles/aws-example.values.yaml` | S3 + IRSA |
| `profiles/gcp-example.values.yaml` | GCS + GKE Workload Identity |
| `profiles/azure-example.values.yaml` | Blob + Entra Workload ID |
| `profiles/aws-amp-fanout.values.yaml` | S3 for logs; metrics to the bundled Thanos **and** Amazon Managed Prometheus at once |

> [!TIP]
>  Read the Azure profile's header before copying it. Entra Workload ID needs a pod label as well as the ServiceAccount annotation, and the two subcharts take that label under different keys — `loki.loki.podLabels` for Loki, `thanos.global.commonLabels` for Thanos, which has no `podLabels` of its own.

### On-Premises Kubernetes Cluster with Access to Cloud Object Storage (S3, GCS, Azure Blob Storage, etc.)

Without a cloud identity provider there is no workload identity to bind, so credentials become **static keys supplied as a Secret** — the documented escape hatch rather than the recommended path. Both backends read them by reference:

- Loki takes them under `loki.loki.storage.object_store.<backend>`; prefer supplying the values through `loki.<component>.extraEnvFrom` (a `secretRef`) over inlining them, since inline values render into a ConfigMap in plaintext.
- Thanos takes them inside `thanos.global.objstore.config`, which becomes a Secret when `createSecret: true`.

Any S3-compatible endpoint works, including Ceph RGW, MinIO, and rustfs.
The chart's own tier-2 E2E runs against [rustfs](https://github.com/rustfs/rustfs).

`profiles/s3-compatible.values.yaml` sets up both backends for one of these stores.
Its header has the commands that create the two Secrets it reads: the Thanos objstore document, and a pair of environment variables for Loki.
Write the endpoint as `HOST:PORT` with no scheme, because the objstore client rejects one.
Set `insecure: true` for a store that serves plain HTTP.

> [!WARNING]
>  The chart's validators grade credential handling and will tell you when a cloud backend has neither an identity annotation nor inline credentials — at which point the component falls back to ambient node credentials, which usually means it silently works in one cluster and fails in another. Read the render output rather than assuming silence.

## Customizing your Helm Installation

The `materialize-monitoring` Helm chart is designed to be highly customizable, so you can easily integrate with your existing observability infrastructure.

Typically, you would want to create a values.yaml file that has your
specific configurations.
You can start fresh, or start from the profiles in the chart's `profiles/` directory.

> [!WARNING]
>  Be aware that when merging examples together that you do not have
>  multiple of the same key on the same level since they do not automatically merge.
>  YAML is whitespace sensitive.

You must specify `-f YOUR_VALUES.yaml` in your `helm install`/`helm upgrade` command to apply these customizations.
These are automatically overlaid on top of the default values of the
chart, so you only need to specify the values that are different from the default.

> [!INFO]
>  This documentation may refer to values in dotted notation (e.g., `component.subcomponent.key=value`)
>  which corresponds roughly to this YAML structure:
>
>  ```yaml
>  component:
>    subcomponent:
>      key: value
>  ```

### Get the profiles {#get-the-profiles}

The profiles ship inside the chart package, so you don't need to download them one at a time.
Pull the chart and unpack it:

```bash
helm pull oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring --version VERSION --untar
```

Replace `VERSION` with the chart version you install.

Every profile is then at `materialize-monitoring/profiles/`, and you can pass each one with `-f`.
Pull the same version you install, because a profile can name values that exist only in that version.

### Choosing which components run, via tags

Which subcharts install is driven by `tags`, and the semantics are **OR**: a component runs if *any* tag covering it is true. There is no need to disable a group before enabling one member.

| Tag | Covers |
|---|---|
| `tags.default` | everything below except metrics-server. `true` by default |
| `tags.bundled-backends` | Loki, Thanos, Alertmanager |
| `tags.managed-grafana` | Grafana and grafana-operator |
| `tags.pipeline` | both Alloy roles (agent + gateway) |
| `tags.cluster-metrics` | kube-state-metrics, node-exporter, and metrics-server. metrics-server installs only through this tag or `tags.metrics-server`, because most clusters already run one |

Per-chart overrides — `tags.loki`, `tags.thanos`, `tags.alloy-agent`, `tags.alloy-gateway`, `tags.grafana-standalone`, `tags.grafana-operator`, `tags.alertmanager`, `tags.kube-state-metrics`, `tags.metrics-server` — are OR'd on top.

So a Loki-only install is `tags.default: false` plus `tags.loki: true`, and adding Thanos to a default install needs nothing at all.

### Disabling a Component

Each subchart also has an `enabled` circuit breaker that takes **precedence over every tag**. Setting `loki.enabled: false` turns Loki off even with `tags.default: true`, which is the reliable way to subtract one component from an otherwise default install.

### Split the stack across releases {#split-releases}

You can install the stack as several releases of the chart, so that each part has its own owner or upgrade cadence.
For example, one release runs the pipeline, a second runs the backends, and a third runs Grafana.

Each release then addresses Services that another release runs, such as the gateway writing to Thanos Receive.
The render fails on an address that names a component its release doesn't run, unless `otherReleases` says that another release runs it.

To split the stack, configure the releases as follows:

1. Pass every release the same values files.
   Both ends of a hop read some settings, such as the gateway's TLS, and each release renders and checks its end from its own values.
2. In each release, set `tags` to the components that release runs.
3. In each release, set `otherReleases.COMPONENT: true` for each component that another release runs.
   Replace `COMPONENT` with `alloy-agent`, `alloy-gateway`, `loki`, `thanos`, or `alertmanager`.
4. Keep each resource that belongs to no component in one release, and turn it off in the others.

The following table lists the resources that belong to no component, the release that keeps them, and the values that you set to `false` in every other release:

| Resources | Keep them in | Set to `false` elsewhere |
|---|---|---|
| PriorityClasses | Any one release | `priorityClasses.create` |
| Grafana instance, dashboard folders, and data sources | The release that runs Grafana | `connections.grafana.enabled`, `connections.datasources.enabled`, and `dashboards.config.grafana.enabled` |
| Materialize, Materialize operator, and CNI PodMonitors | The release that runs the gateway | `serviceMonitor.enabled` under each of `materialize.environmentd`, `materialize.environmentdSQL`, `materialize.clusterd`, `materialize.balancerd`, `materialize.console`, and `materialize-operator`, and `networking.cni.*.enabled` |

Install the release that keeps the PriorityClasses first.
The other releases warn that the classes have to exist already, and the API server rejects their pods until they do.

The release that runs the gateway keeps the PodMonitors because it installs the PromQL alert rules, and it chooses which rules apply from the scrapes and components it runs itself.
For the same reason, run kube-state-metrics, node-exporter, and Loki in that release to keep their alert rules.
The log-derived alert rules install only in a release that runs both the gateway and Loki.

<!-- TODO(DEP-473): derive rule capabilities and the LogQL rule sync from otherReleases, then drop the two sentences before this note and the one after the example. -->

For example, the following values split the stack into a pipeline release and a backends release that also runs Grafana.
Each release also takes the shared values files.

```yaml
# pipeline.values.yaml
tags:
  default: false
  pipeline: true
  kube-state-metrics: true
  node-exporter: true
otherReleases:
  loki: true
  thanos: true
  alertmanager: true
connections:
  grafana:
    enabled: false
  datasources:
    enabled: false
dashboards:
  config:
    grafana:
      enabled: false
```

```yaml
# backends.values.yaml
tags:
  default: false
  bundled-backends: true
  managed-grafana: true
otherReleases:
  alloy-agent: true
  alloy-gateway: true
priorityClasses:
  create: false
materialize:
  environmentd:
    serviceMonitor:
      enabled: false
  environmentdSQL:
    serviceMonitor:
      enabled: false
  clusterd:
    serviceMonitor:
      enabled: false
  balancerd:
    serviceMonitor:
      enabled: false
  console:
    serviceMonitor:
      enabled: false
materialize-operator:
  serviceMonitor:
    enabled: false
networking:
  cni:
    aws-vpc:
      enabled: false
    cilium:
      enabled: false
```

This layout runs Loki apart from the gateway, so Loki's own alert rules and the log-derived alert rules don't install.

A default address names the component's namespace from the values, such as `thanos.namespaceOverride`.
Because every release takes the same values files, each one resolves a component to the same namespace.

### Sizing

The chart's defaults target a **medium** deployment, so the sizing profiles are deltas in either direction rather than a full configuration:

Each backend has its own pair, because they size off different axes — Loki off log throughput, Thanos off active series and object count.
The Alloy gateway sizes off active series as Thanos does, and has only a large profile, to pair with `thanos-large`.
Pick one from each row you deploy; they compose.

| Profile | Use |
|---|---|
| `profiles/loki-small.values.yaml` | dev, or a constrained node pool |
| `profiles/loki-large.values.yaml` | high-volume logging |
| `profiles/thanos-small.values.yaml` | dev, or a constrained node pool |
| `profiles/thanos-large.values.yaml` | high-cardinality metrics; also enables the Thanos query-frontend and repoints the datasource at it |
| `profiles/alloy-gateway-large.values.yaml` | the gateway in front of high-cardinality metrics; pair it with `thanos-large` |
| *(none)* | medium — the chart defaults, for either backend |
| `profiles/loki-test.values.yaml` | CI only: SingleBinary Loki on local filesystem, no object storage |
| `profiles/kind.values.yaml` | CI only: shrinks **every** workload to fit one `kind` node. Sizing only — see below |

See Production Best Practices for the envelope each tier assumes: [logging throughput](../../operating/production-best-practices/loki/#sizing-the-logging-backend) for Loki, [active series and collections](../../operating/production-best-practices/thanos/#sizing-the-metrics-backend) for Thanos, including how to pick a tier from cluster inventory before you have any metrics to measure.

#### The `kind` profile is sizing only, and composes last {#kind-profile}

The chart defaults request roughly 33Gi of memory and 9 CPU in total, which no standard CI runner will schedule — pods sit Pending and it reads like a chart bug rather than a capacity one.
`profiles/kind.values.yaml` cuts that to under 4Gi and about 1.6 CPU.

It sets **container requests and limits, volume sizes, and cache allocations, and nothing else**: no feature toggles, no `tags`, and deliberately **no replica counts**.
Compose it last so its sizes win:

```bash
helm install mzmon . -f profiles/loki-test.values.yaml -f profiles/kind-tier1.values.yaml -f profiles/kind.values.yaml
```

> [!INFO]
>   **Why no replica counts.** `loki-test` *disables* Loki's distributed components by setting `replicas: 0` on them, so a replica count in a sizing overlay would switch them back on — and Loki then refuses to render at all, with `more than zero replicas configured for both the monolithic and distributed targets`. Separately, Loki's ingesters and Thanos Receive both sit at the replication-factor floor of 3, and the ring behaviour they provide is much of what an E2E run exists to prove. So this profile shrinks each pod and leaves the number of them to whoever owns the topology: three tiny pods, not one big one.
>
>   Two sizing traps it has to work around, both of which fail as an OOM rather than as a small install if you only lower the request: Thanos Store Gateway holds a 2GB chunk pool and a 250MB index cache by default, and memcached derives its pod request from `allocatedMemory`. Both are shrunk explicitly.

### Other shape overlays

| Profile | Use |
|---|---|
| `profiles/existing-grafana.values.yaml` | point at a Grafana you already run instead of installing one |
| `profiles/grafana-postgres.values.yaml` | Grafana state in Postgres rather than SQLite — the production shape |
| `profiles/grafana-pvc.values.yaml` | Grafana state on a PersistentVolume — durable, but still one replica. For a Helm-only install with no database |
| `profiles/grafana-ingress.values.yaml` | make Grafana reachable over an Ingress, internal by default and TLS-terminated. Pair it with one of the two above |
| `profiles/grafana-https.values.yaml` | have Grafana serve HTTPS itself, from the certificate `certificates.external` issues, for a Grafana behind an L4 `LoadBalancer` Service. See [Terminating TLS](../../dashboards/grafana/architecture/#terminating-tls) |
| `profiles/scheduling.values.yaml` | node selector, tolerations, and priority-class names, fanned out to every subchart. Edit the four anchors at the top; see below |
| `profiles/storage-class.values.yaml` | one StorageClass, aimed at the four workloads that claim a volume. Edit the single anchor at the top |
| `profiles/no-storage-class.values.yaml` | for clusters with **no StorageClass**. Puts the same four workloads, and Grafana, on `emptyDir` and requests node disk for them instead. Grafana then keeps UI changes only until it restarts. Compose it last. On an existing install, delete the four StatefulSets first; see [StatefulSet fields that cannot be patched](../../operating/upgrading/#statefulset-fields-that-cannot-be-patched) |
| `profiles/no-zone-spread.values.yaml` | for clusters with **no zone labels, or one zone**. Without it Thanos Receive and Loki's ingesters stay Pending; see [Production Best Practices](../../operating/production-best-practices/stack-wide/#fewer-than-two-zones) |
| `profiles/s3-worm.values.yaml` | archive a copy of the logs to an S3 bucket with Object Lock, for compliance retention. The bucket and its lock are yours to create; the header has the steps, and see [Log compliance](../../operating/production-best-practices/log-compliance/) |
| `profiles/s3-compatible.values.yaml` | Ceph RGW, MinIO, or another S3-compatible store with static keys, for both backends. The keys come from two Secrets you create; the header has the commands |
| `profiles/adhoc.values.yaml` | the whole stack in one file: one replica of everything, no volumes, no NetworkPolicies. For troubleshooting, not production; see [Ad-hoc install](../adhoc/) |
| `profiles/split-namespace.values.yaml` | one namespace per subchart. Changes every workload-identity subject; see [Namespace layout](../../operating/production-best-practices/stack-wide/#namespace-layout) |
| `profiles/noop.values.yaml` | a release that creates no resources. Install it first, then turn components on over it one tag at a time |
| `profiles/otel-metrics-fanout.values.yaml` | additional metric destinations (GCM, Datadog) with per-destination importance tiers |
| `profiles/otlp-metrics-honeycomb.values.yaml` | a generic OTLP metrics backend |

### Hardened images and private registries {#registry-profiles}

`profiles/registry/` repoints the stack at a hardened-image vendor and wires up the pull secret that vendor's registry needs.

| Profile | Use |
|---|---|
| `profiles/registry/pull-secret.values.yaml` | name a `dockerconfigjson` Secret on every workload. Compose it first; it sets no registries, so it works for a mirror as well as a vendor |
| `profiles/registry/mirror.values.yaml` | a private mirror of the upstream images — same binaries, different host |
| `profiles/registry/chainguard.values.yaml` | Chainguard Images — `cgr.dev/<ORG>/<image>` |
| `profiles/registry/docker-hardened-images.values.yaml` | Docker Hardened Images — `docker.io/<ORG>/dhi-<image>` |

Compose the pull secret first, then one of the others:

```bash
helm install mzmon . -f profiles/registry/pull-secret.values.yaml -f profiles/registry/mirror.values.yaml
```

#### Mirroring {#mirror-profile}

A mirror changes where each image is pulled from and nothing about the image itself — same binary, same digest, same tag — so it is the least disruptive option here and the one most often mandated rather than chosen.
It is also the only one that can carry the Alloy image, since that is a Materialize build rather than something a hardened-image vendor publishes.

Check first whether you need chart values at all.
Mirroring happens at two layers, and only one is a chart concern:

- **At the node** — containerd's `registry.mirrors` / `hosts.toml`, or an `ImageDigestMirrorSet` on OpenShift — redirects pulls transparently while manifests keep naming the upstream registry. If you have this, change nothing. Rewriting references in values bypasses the indirection you set up and leaves the same mapping maintained in two places.
- **In the manifest** — what `mirror.values.yaml` does. Needed when you cannot reach node configuration, which covers most managed control planes, or when policy requires the mirror to be visible in the manifest rather than inferred from cluster state.

The profile assumes one project per upstream registry, the Harbor proxy-cache and Artifactory remote-repository shape, and this stack pulls from four: `docker.io`, `quay.io`, `registry.k8s.io`, and `ghcr.io`.
Four anchors at the top carry those; if your mirror is flat and path-preserving instead, set all four to the same value.
Four images spell their registry inside `image.repository` rather than taking a separate `registry` key, so anchors cannot reach them and they are written out in full — they are marked `HAND-EDIT` at the line, and missing one is the likely way to get this half-applied.

The pull-secret overlay is a separate file because the subcharts do not agree on which global to read.
Alloy reads `global.image.pullSecrets`; Thanos, Grafana, kube-state-metrics and node-exporter read `global.imagePullSecrets`; and Loki, grafana-operator, Alertmanager, metrics-server, and the postgres-exporter read neither and need their own key.
Setting only `global.imagePullSecrets` leaves Loki — the largest pod count in the release — pulling anonymously, which surfaces as `ImagePullBackOff` on the ingesters long after `helm install` reports success.

> [!WARNING]
>   `global.imageRegistry` is not the one-line version of the mirror profile.
>   It misses Alloy (which reads `global.image.registry`) and Alertmanager and metrics-server (which carry the host inside `image.repository` and have no `registry` key) — each of which then keeps pulling from the internet rather than erroring.
>   In the Loki chart it also outranks every per-component `image.registry`, so setting it alongside a profile silently overrides everything that profile chose.

Each vendor profile's header lists what it deliberately leaves on an upstream registry.
Common to both: the Alloy image is a Materialize build carrying the custom components the pipelines are written against, so it is a rebuild rather than a retag — which is why a mirror can carry it and a hardened rebuild cannot.

The three Jobs this chart renders itself — the `pre-delete` cleanup hook and the two Alloy pre-install validators — read both globals directly, so the pull-secret overlay covers them with nothing extra to set.
Confirm the cleanup hook's image is pullable before you rely on it: it runs at `pre-delete`, so an image it cannot pull hangs `helm uninstall` on the hook rather than failing an install you can retry.

> [!WARNING]
>   Hardened images run as their own non-root UID, which is generally not the UID the upstream chart writes into `securityContext` — Grafana's chart assumes 472, Loki's assumes 10001.
>   A mismatch renders and schedules cleanly and then crash-loops on a volume the container cannot write.
>   Check the UID before pointing one of these at a cluster that holds data.

#### Why there is no Bitnami profile {#no-bitnami-profile}

Bitnami Secure Images publishes hardened builds of nearly everything in this stack, so its absence here is deliberate rather than an oversight.

The two profiles above are retags: Chainguard and DHI rebuild the upstream image and keep its entrypoint, arguments, and filesystem layout, so a values change is the whole change.
Bitnami's images are built for *Bitnami's own charts* — Bitnami entrypoint scripts, `/opt/bitnami` paths, UID 1001 — while the subcharts here are the upstream Grafana, Thanos, and prometheus-community ones, which pass their own arguments and mount config at upstream paths.
Reconciling that is per-component work no values file can express, which is the part a profile could not have finished for you.

Three concrete things sit on top of that, if you are weighing the port anyway:

- Bitnami publishes no `loki-canary`, and the canary is **on by default** — so an otherwise-complete swap is broken until you also set `loki.lokiCanary.enabled: false`. There is likewise no `k8s-sidecar`, `prometheus-config-reloader`, or `access-log-exporter`, though all three are disabled by default here.
- Bitnami tags carry a distro and revision suffix (`3.7.6-debian-12-r0`) rather than plain semver. The `prometheus-node-exporter` chart feeds its tag to `semverCompare`, so that suffix **fails the render outright** with `invalid semantic version` until you also set `node-exporter.version` to the upstream version the tag was built from.
- The catalog is subscription-gated. The free `docker.io/bitnamisecure` namespace carries a small sampler that includes none of these applications, so there is no anonymous tag to pin against.

### Disabling a Component

If you want further control of the managed components, you can selectively disable components in the `materialize-monitoring` Helm chart by setting the `enabled` field for that component to `false` in your `YOUR_VALUES.yaml` file or via `--set` in your `helm install`/`helm upgrade` command.

#### Scheduling: where each subchart wants it {#scheduling-profile}

The subcharts disagree about where scheduling settings go, which is the whole reason this is a profile rather than three `--set` flags.
`thanos.global` covers everything Thanos runs; `loki.defaults` covers everything Loki runs *except* three components that render from their own templates; Alloy puts it under `controller`; the rest take it at the top level.
A selector written to the wrong one of those renders perfectly and does nothing.

**Edit the four anchors at the top of the file and nothing else** — every fan-out site aliases them.
The two class names match the chart's defaults, so they are a no-op until you change them; aliasing both the created classes and all eleven references off one anchor is what makes renaming them a two-line edit that cannot half-apply.

> [!WARNING]
>   **A nodeSelector and a toleration are not two spellings of the same idea, and per-node collectors need them treated differently.**
>
>   A **nodeSelector narrows** where a pod may run. On a DaemonSet whose job is to observe every node, that is a silent blind spot rather than a placement preference — an `alloy-agent` constrained to a workload pool simply stops collecting logs from everywhere else, and no dashboard shows a hole where the nodes should be. **Tolerations widen** placement, which is exactly what a DaemonSet wants so it can reach tainted, spot, and system pools.
>
>   So `alloy-agent` receives tolerations and never a selector. `node-exporter` receives neither: its chart default already tolerates *every* `NoSchedule` taint, and a toleration list would **replace** that rather than extend it, because Helm merges maps but overwrites lists.

`metrics-server` takes a selector and tolerations but deliberately no priority class — it stays on the upstream `system-cluster-critical`, because it backs the metrics API that HPAs and the Materialize Console read, which makes it cluster plumbing rather than monitoring.

**Terraform users need neither file.** The module's `node_selector`, `tolerations`, and `storage_class` variables carry the same maps and take the values directly. The two copies are kept honest by `make terraform-render`, which plans each example, renders the chart against the values it composed, and asserts that every pod template carries the selector and every `volumeClaimTemplate` carries the class — so a subchart that renames a key fails in this repository rather than in an apply.


## Initial Installation

CRDs first, then the chart with `--skip-crds`. Both releases go in the same namespace; the CRDs are cluster-scoped, so that namespace only holds the release metadata.

```bash
helm install mzmon-crds oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring-crds \
  --namespace monitoring --create-namespace \
  --version X.Y.Z --wait
```

```bash
helm install mzmon oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring \
  --namespace monitoring --skip-crds \
  --version X.Y.Z \
  -f my-values.yaml \
  --timeout 15m
```

The dashboards ship in charts of their own, one per Grafana folder, and the main chart doesn't install them.
Without these releases, Grafana comes up with its data sources and folders but no dashboards:

```bash
helm install mzmon-dashboards oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring-dashboards \
  --namespace monitoring \
  --version X.Y.Z
helm install mzmon-dashboards-infra oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring-dashboards-infra \
  --namespace monitoring \
  --version X.Y.Z
helm install mzmon-dashboards-meta oci://ghcr.io/materializeinc/helm-charts/materialize-monitoring-dashboards-meta \
  --namespace monitoring \
  --version X.Y.Z
```

The first carries the Materialize environment dashboards, the second the platform underneath it, and the third the monitoring stack itself.
Install the ones you want.
Their defaults match a `materialize-monitoring` release named `mzmon`.
For a different release name, see [Importing dashboards via Grafana Operator](../../dashboards/grafana/grafana-operator/#importing-dashboards-via-grafana-operator).

Pin `--version` on each.
The CRDs chart, the main chart, and the dashboards charts have separate lifecycles, so they don't share a version.
The dashboards charts share one version among themselves.
For the pairs that are tested together, see [Compatibility](../../reference/compatibility/).

A few flags earn their place:

- **`--timeout 15m`.** Helm's default is 5 minutes, and a first install brings up Loki, Thanos, Grafana, Alertmanager, and both Alloy roles together. If it still times out, **do not raise it again** — a timeout almost always means a pod is broken rather than slow. See [Troubleshooting](../../operating/o11y-troubleshooting/#start-here-a-timeout-is-not-a-duration-problem).
- **`--wait` on the CRDs release only.** The main chart runs pre-install validation Jobs; if you add `--wait` there, add `--wait-for-jobs` too, or their verdict is never observed and a bad config rolls anyway.
- **Not `--atomic`** on a first install. A rollback destroys the evidence of which component failed, and this stack has enough moving parts that the diagnostic is usually worth more than the cleanup.

### Verify it came up

The chart's validators print to `NOTES.txt`, so read the install output rather than assuming silence means success — warnings there are the earliest signal that a backend key or a quorum setting is wrong.

```bash
kubectl --namespace monitoring get pods
kubectl --namespace monitoring get grafana,grafanadatasource,grafanamanifest
```

Grafana is `ClusterIP`, so reach it with a port-forward:

```bash
kubectl --namespace monitoring port-forward svc/grafana 3000:80
```

The admin credentials are in the `grafana` Secret (keys `admin-user` and `admin-password`).

> [!INFO]
>  The chart generates that password and **reuses it across `helm upgrade`**, because the Grafana chart looks the existing Secret up before generating.
>
>  That lookup returns nothing during `helm template` and `--dry-run`, so any render-only pipeline — most [GitOps](../gitops/) setups — regenerates the password on **every sync**. Supply your own Secret and set `grafana.grafana.admin.existingSecret` there. The Terraform module does exactly this, for exactly this reason.

### Override a validation check {#footgun-overrides}

The chart checks your values every time it renders.
An error fails the render with `Validation failed:`, and a warning prints in the install notes.
Fix the value when you can, because each check catches a configuration that installs cleanly and then fails quietly.

If a check fails because another release of this chart runs the component, set `otherReleases` instead.
For more information, see [Split the stack across releases](#split-releases).

When a check is wrong about your install, `footgunOverrides` changes how the chart reports it.
Each entry is a regular expression that matches anywhere in a message:

`downgradeErrors`
: An error that matches is reported as a warning instead, and the render continues.
  An expression that matches no error adds a warning of its own.

`silenceWarnings`
: A warning that matches is dropped.
  A downgraded error is never dropped.

For example, the chart treats any in-cluster URL that contains `thanos-receive` as its own Thanos.
If a different chart installed your Thanos with a Service of that name, the following values let the release render:

```yaml
footgunOverrides:
  downgradeErrors:
    - 'pipeline\.destinations\.thanos\.url points at the bundled Thanos'
```

The overrides can't change a required value, a template that fails while it renders, or a subchart's own checks.
With the Terraform module, set them in `additional_values`.
For the full rules, see [Footgun overrides](../../reference/helm/materialize-monitoring-values/#footgun-overrides).

## After changing values

**Restart Alloy after any pipeline or filter change.** This is the one place the chart cannot own its own rollout, and it is the reverse of what a chart normally guarantees: a `helm upgrade` that reports success can leave both Alloy roles serving the *previous* configuration indefinitely.

```bash
kubectl --namespace monitoring rollout restart deployment/alloy-gateway daemonset/alloy-agent
```

The mechanism, and why a reload cannot substitute for a restart, is in [Production Best Practices](../../operating/production-best-practices/alloy/#restart-after-a-config-change). The short version: the pipeline's `-env` ConfigMaps are consumed with `envFrom`, and environment variables are fixed at container start, so neither Alloy's `/-/reload` nor a config-reloader sidecar can pick up a filter change.

## Going to production

[Production Best Practices](../../operating/production-best-practices/checklist/) is the deployment checklist, ordered by what goes wrong if you skip an item and tagged with who owns it: the chart, you as the chart consumer, or you as the operator.

On the Helm path every `[consumer]` item is yours, including the buckets and workload-identity bindings that the [Terraform modules](../terraform/) would otherwise create.

## Upgrading and uninstalling

- [Upgrading](../../operating/upgrading/) — ingester rollouts are ordered and readiness-gated, so budget roughly a minute per ingester and raise your client's timeout accordingly.
- [Uninstalling](../../operating/uninstalling/) — a `pre-delete` hook now clears the Grafana custom resources while grafana-operator is still running, so an ordinary `helm uninstall` no longer deadlocks on finalizers with no remover. Read this before tearing down a release **installed before that hook existed**, or one you plan to remove with `--no-hooks`.

## Reference

- [Chart values](../../reference/helm/materialize-monitoring-values/) — every value, generated from `values.yaml`
- [CRDs](../../reference/crds/) — what the CRDs chart installs
- [Compatibility](../../reference/compatibility/) — chart, CRDs chart, and Terraform module versions
