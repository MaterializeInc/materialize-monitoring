# ==============================================================================
# Chart selection
# ==============================================================================

variable "chart_registry" {
  description = "OCI registry holding the materialize-monitoring charts. Override for a mirrored or air-gapped registry."
  type        = string
  default     = "oci://ghcr.io/materializeinc/helm-charts"
  nullable    = false
}

variable "chart_version" {
  description = <<-EOT
    Version of the materialize-monitoring chart.

    Leave null, which is the supported path: the module reads the version out of the chart's own
    `Chart.yaml` in this repository, so a module ref always installs the chart it shipped with and
    the two cannot drift. Set it only to pin a chart version different from the module's.
  EOT
  type        = string
  default     = null
}

variable "crds_chart_version" {
  description = "Version of the materialize-monitoring-crds chart. Read from its `Chart.yaml` when null, like `chart_version`. Tracked separately because the CRDs chart has a deliberately looser lifecycle."
  type        = string
  default     = null
}

variable "dashboards_chart_version" {
  description = "Version of the three dashboards charts, which share one version stream. Read from each chart's `Chart.yaml` when null, like `chart_version`. Tracked separately because the dashboards ship on a version stream of their own."
  type        = string
  default     = null
}

variable "enable_dashboards" {
  description = <<-EOT
    Install the dashboards charts: materialize-monitoring-dashboards for the Materialize
    environment, materialize-monitoring-dashboards-infra for the platform underneath it, and
    materialize-monitoring-dashboards-meta for the monitoring stack itself.

    The dashboards are Helm releases of their own, one per Grafana folder, because Helm stores a
    release in a Kubernetes Secret and a Secret may not exceed 1 MiB, which the rendered set had
    grown past. The module installs them against the folders and Grafana instance the main release
    creates, so they stay in step without either side having to discover the other.

    Set false when dashboards are managed elsewhere — a platform team's own Grafana provisioning,
    or a GitOps pipeline that owns them.
  EOT
  type        = bool
  default     = true
  nullable    = false
}

variable "dashboards_selected" {
  description = <<-EOT
    Dashboard filename-stem patterns to install, matched against every dashboard in the three
    dashboards charts.

    Null leaves the charts' own default, which is every dashboard. Narrow it to hold one back —
    `env-upgrade` depends on operator instrumentation that not every Materialize version has. A
    dashboards chart the patterns match nothing in is not installed.
  EOT
  type        = list(string)
  default     = null
}

variable "dashboards_instance_selector" {
  description = <<-EOT
    Labels selecting the Grafana instance the dashboards are pushed into.

    Null derives the label the main chart puts on its own `Grafana` resource, which is correct
    unless that release narrowed the selector through `connections.grafana.labels` in
    `additional_values` — the dashboards charts cannot read that, so set the same map here.
  EOT
  type        = map(string)
  default     = null
}

variable "dashboards_allow_cross_namespace_import" {
  description = <<-EOT
    Allow the dashboards to match a Grafana instance outside their own namespace.

    Required when the `Grafana` resource lives somewhere other than `namespace`, which is what the
    chart's `split-namespace` profile does. Not inferred: the module cannot see where an
    `additional_values` override put the instance.

    Note that the CRDs forbid turning this back off in place; the resource has to be recreated.
  EOT
  type        = bool
  default     = false
  nullable    = false
}

variable "install_timeout" {
  description = "Timeout for each Helm release, in seconds. Well above Helm's 300s default: a first install brings up Loki, Thanos, Grafana, and both Alloy roles together."
  type        = number
  default     = 900
  nullable    = false
}

# ==============================================================================
# Placement
# ==============================================================================

variable "namespace" {
  description = "Namespace to install the monitoring stack into."
  type        = string
  default     = "monitoring"
  nullable    = false
}

variable "create_namespace" {
  description = "Whether this module creates the namespace. Defaults to false because the Materialize operator module already creates `monitoring` in the supported topology."
  type        = bool
  default     = false
  nullable    = false
}

variable "cluster_name" {
  description = <<-EOT
    Name of the Kubernetes cluster, stamped as the `cluster` label on every log line, metric
    sample and alert the stack produces. Written to the chart's `clusterName`.

    Set it whenever more than one cluster writes to the same log or metrics store, or notifies the
    same channel or incident tool — the label is the only thing that tells them apart. Null leaves
    the chart's default, `default`.
  EOT
  type        = string
  default     = null

  validation {
    # The value is rendered through Helm's `tpl` and spliced into an Alloy Go template, so
    # template delimiters and quoting characters would break both. Every managed Kubernetes
    # service's cluster naming rules fit inside this.
    condition     = var.cluster_name == null || can(regex("^[A-Za-z0-9][A-Za-z0-9._-]*$", var.cluster_name))
    error_message = "cluster_name must start with a letter or digit and contain only letters, digits, '.', '_', and '-'."
  }
}

variable "enable_monitoring_crds" {
  description = <<-EOT
    Install the materialize-monitoring-crds chart (prometheus-operator and grafana-operator CRDs).

    Set false when the cluster already has them from elsewhere — kube-prometheus-stack, or a
    platform team that owns CRDs centrally — since Terraform would otherwise fail trying to
    create objects it does not own.

    Every CRD carries `helm.sh/resource-policy: keep`, so destroying this release, or turning
    this off later, leaves the CRDs and every custom resource in the cluster in place. Removing
    the CRDs is a deliberate step of its own; see the "Uninstalling" page in the docs.
  EOT
  type        = bool
  default     = true
  nullable    = false
}

# ==============================================================================
# Materialize integration
# ==============================================================================

variable "materialize_instance_namespace" {
  description = "Namespace the Materialize instance runs in. Used to scope scrape targets."
  type        = string
  default     = "materialize-environment"
  nullable    = false
}

variable "materialize_operator_namespace" {
  description = "Namespace the Materialize operator runs in."
  type        = string
  default     = "materialize"
  nullable    = false
}

variable "enable_sql_scraper" {
  description = <<-EOT
    Enable the SQL-on-scrape collector against environmentd.

    On by default. The chart currently works with an empty password.
  EOT
  type        = bool
  default     = true
  nullable    = false
}

variable "sql_scraper_password" {
  description = "Password for the SQL scraper's database user."
  type        = string
  default     = ""
  sensitive   = true
}

variable "install_metrics_server" {
  description = <<-EOT
    Install metrics-server as part of this stack.

    Leave false when the Materialize operator module installs it (the default topology), and set
    it true when that module has `install_metrics_server = false` — otherwise nothing provides the
    metrics API and the Materialize Console silently loses cluster metrics.
  EOT
  type        = bool
  default     = false
  nullable    = false
}

variable "install_node_exporter" {
  description = <<-EOT
    Install node-exporter as part of this stack.

    On by default: node-level metrics are part of the stack's baseline, and nothing else in it
    collects them. Set false when the cluster already runs its own node-exporter DaemonSet — a
    second one wastes a per-node slot and produces the same series twice under two `job` labels,
    which double-counts in any `sum()` over them.

    This writes the chart's `node-exporter.enabled` circuit breaker rather than a tag. Tags are
    OR'd, so `tags.node-exporter = false` would not turn it off while `tags.default` is true.
  EOT
  type        = bool
  default     = true
  nullable    = false
}

variable "kube_state_metrics_pod_labels" {
  description = <<-EOT
    Pod labels to publish on `kube_pod_labels`, in addition to the Materialize ones the chart names.

    An ownership label for cost-center allocation is the expected use. Each arrives as
    `label_<key>`, with every character outside `[a-zA-Z0-9_]` mapped to `_`, and joins to any
    `kube_pod_*` family on `namespace` and `pod`.

    Appended to the chart's `pods` allowlist entry rather than replacing it. Setting
    `kube-state-metrics.metricLabelsAllowlist` through `additional_values` instead replaces the
    whole list, node labels included.

    Name each label. `*` copies every label on every pod, and is refused.
  EOT
  type        = list(string)
  default     = []
  nullable    = false

  # A Kubernetes label key: an optional DNS-subdomain prefix and a name of at most 63 characters.
  # The check also keeps `*`, `,` and `]` out of the flag, any of which would change what the
  # allowlist means rather than fail to parse.
  validation {
    condition = alltrue([
      for key in var.kube_state_metrics_pod_labels :
      can(regex("^([a-z0-9]([-a-z0-9]*[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*/)?[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", key))
    ])
    error_message = format(
      "kube_state_metrics_pod_labels must hold Kubernetes label keys, not patterns. Invalid: %s.",
      join(", ", [
        for key in var.kube_state_metrics_pod_labels : jsonencode(key)
        if !can(regex("^([a-z0-9]([-a-z0-9]*[a-z0-9])?(\\.[a-z0-9]([-a-z0-9]*[a-z0-9])?)*/)?[A-Za-z0-9]([-A-Za-z0-9_.]{0,61}[A-Za-z0-9])?$", key))
      ]),
    )
  }
}

# ==============================================================================
# Sizing
# ==============================================================================

variable "sizing" {
  description = <<-EOT
    Deployment size. The chart's defaults target `medium`, and the small/large profiles are deltas
    from it, so `medium` intentionally applies no profile at all.

    `large` also applies `alloy-gateway-large`. A component with no profile at a size keeps the
    chart default.

    Profiles are read from the chart directory in this repository at the same commit as the pinned
    chart version, so they cannot drift from it.
  EOT
  type        = string
  default     = "medium"
  nullable    = false

  validation {
    condition     = contains(["small", "medium", "large"], var.sizing)
    error_message = "sizing must be one of: small, medium, large."
  }
}

# ==============================================================================
# Object storage and workload identity
# ==============================================================================

# Keep this type expression free of blank lines and comments: terraform-docs
# publishes it verbatim, and the docsite renders it inside a raw HTML block that
# a blank line would terminate.
variable "object_storage" {
  description = <<-EOT
    Buckets and workload identity for the logging and metrics backends, supplied by the per-cloud
    wrapper module. Leave null to configure storage yourself through `additional_values`.

    `cloud` selects the objstore dialect. The `*_service_account_annotations` maps carry the
    workload-identity annotation for each component's ServiceAccount — the chart validates that the
    annotation's cloud matches the objstore backend, so a mismatched pair fails at render time
    rather than at pod start.

    `azure_storage_account` is required when `cloud` is `azure`, and only then: both Loki and Thanos
    name the account separately from the container. Azure needs nothing else — the annotation plus
    the pod label the module applies are all the Entra webhook requires.

    `endpoint` applies to `aws` only, and both backends need one — their shared objstore client
    rejects an empty endpoint rather than resolving the AWS SDK's regional default. It is optional
    because the module derives `s3.<region>.amazonaws.com` from `region`, falling back to the global
    host when neither is given; name it to point at a VPC endpoint or an S3-compatible store.
  EOT
  type = object({
    cloud                               = string
    loki_bucket                         = string
    thanos_bucket                       = string
    region                              = optional(string)
    endpoint                            = optional(string)
    azure_storage_account               = optional(string)
    loki_service_account_annotations    = optional(map(string), {})
    thanos_service_account_annotations  = optional(map(string), {})
    gateway_service_account_annotations = optional(map(string), {})
  })
  default = null

  validation {
    condition = (
      var.object_storage == null ||
      try(var.object_storage.cloud, "") != "azure" ||
      try(var.object_storage.azure_storage_account, null) != null
    )
    error_message = "object_storage.azure_storage_account is required when cloud is \"azure\": both Loki and Thanos name the account separately from the container, and neither can derive it."
  }

  validation {
    condition     = var.object_storage == null || contains(["aws", "gcp", "azure"], try(var.object_storage.cloud, ""))
    error_message = "object_storage.cloud must be one of: aws, gcp, azure."
  }
}

variable "object_storage_access_key_id" {
  description = <<-EOT
    Static access key for an S3-compatible object store, for deployments that have no workload
    identity to bind to — an on-prem or self-hosted store (MinIO, rustfs, Ceph), or a cluster whose
    IAM provider does not trust its OIDC issuer.

    Prefer workload identity wherever it exists: it rotates, and the
    `object_storage.*_service_account_annotations` maps are how it is configured. These two
    variables are the fallback, not the default path.

    Set both or neither. `aws` only — GCS takes a service-account key and Azure a storage-account
    key, neither of which is an access-key pair; configure those through `additional_values`.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

variable "object_storage_secret_access_key" {
  description = <<-EOT
    Secret key paired with `object_storage_access_key_id`.

    Reaches the backends as a Secret in both cases, never a ConfigMap: Thanos already renders its
    objstore config into one, and the module switches Loki's `configStorageType` to `Secret` when
    these are set — the chart's default puts the rendered config in a ConfigMap, which would publish
    this value to anyone with read access to the namespace.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

variable "trust_bundle_ca_pem" {
  description = <<-EOT
    PEM certificates of CAs to trust for outbound TLS, in addition to the images' own roots. Use it
    for an object store, a destination, or an Alertmanager receiver whose certificate comes from a
    private CA, or that sits behind a TLS-intercepting proxy, rather than turning verification off.

    The module writes it to the `mzmon-trust-bundle` ConfigMap, under `ca.crt`, before it installs
    the release. Loki, Thanos, both Alloy roles, and Alertmanager load it alongside their images'
    roots, and roll when it changes. In-cluster TLS between components still trusts only the
    internal CA. Null creates no ConfigMap. To supply the bundle another way, such as from a
    trust-manager `Bundle`, leave this null. See
    https://materializeinc.github.io/materialize-monitoring/operating/securing/#trust-a-private-ca.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.trust_bundle_ca_pem == null || can(regex("-----BEGIN CERTIFICATE-----", var.trust_bundle_ca_pem))
    error_message = "trust_bundle_ca_pem must hold at least one PEM certificate (-----BEGIN CERTIFICATE-----)."
  }
}

variable "trust_bundle_enabled" {
  description = <<-EOT
    Whether to create the trust bundle from `trust_bundle_ca_pem`.

    Null infers it from `trust_bundle_ca_pem`, which is right whenever the PEM is a literal or read
    from a file. Set it explicitly when the PEM comes from a resource created in the same apply,
    such as a `tls_self_signed_cert`.
  EOT
  type        = bool
  default     = null
}

variable "trust_bundle_namespaces" {
  description = <<-EOT
    Namespaces to create the `mzmon-trust-bundle` ConfigMap in. Null uses `namespace` and
    `alertmanager_namespace`.

    Under the chart's `split-namespace` profile, list every namespace a consumer runs in: `loki`,
    `thanos`, `alloy-agent`, `alloy-gateway`, and `alertmanager`. Not inferred: the module cannot see
    where an `additional_values` override put them. The namespaces have to exist before apply.
  EOT
  type        = list(string)
  default     = null

  validation {
    condition     = var.trust_bundle_namespaces == null || length(coalesce(var.trust_bundle_namespaces, [])) > 0
    error_message = "trust_bundle_namespaces must list at least one namespace, or be null to use namespace and alertmanager_namespace."
  }
}

# ==============================================================================
# Extra metrics destinations
# ==============================================================================

variable "google_cloud_metrics" {
  description = <<-EOT
    Also export metrics to Google Cloud Managed Service for Prometheus from the Alloy gateway, over
    OTLP to the Telemetry API. Null disables it; Thanos is unaffected either way.

    `min_importance` picks a metric tier — `essential`, `recommended`, `extended`, `diagnostic`, or
    `all` — and each tier includes the ones below it. This is a cost control: the series land as
    `prometheus.googleapis.com/` metrics, billed per sample ingested, and `all` sends the entire
    surface.

    The project needs the `telemetry.googleapis.com` API enabled. Authentication is ADC only. Bind
    the gateway ServiceAccount to a Google service account holding `roles/monitoring.metricWriter`
    through `object_storage.gateway_service_account_annotations`; failing that it falls back to the
    node's service account, which works only if that account has the role.

    `prefix` is deprecated and ignored. The Telemetry API names every metric
    `prometheus.googleapis.com/<name>/<kind>`, so there is no prefix to choose.
  EOT
  type = object({
    min_importance = optional(string, "recommended")
    prefix         = optional(string)
  })
  default = null

  validation {
    condition = var.google_cloud_metrics == null || contains(
      ["essential", "recommended", "extended", "diagnostic", "all"],
      try(var.google_cloud_metrics.min_importance, ""),
    )
    error_message = "google_cloud_metrics.min_importance must be one of: essential, recommended, extended, diagnostic, all."
  }
}

# Keep this type expression free of blank lines and comments: terraform-docs
# publishes it verbatim, and the docsite renders it inside a raw HTML block that
# a blank line would terminate.
variable "datadog_metrics" {
  description = <<-EOT
    Also export metrics to Datadog from the Alloy gateway. Null disables it; Thanos is unaffected
    either way. Pair it with `datadog_api_key`, which is what actually authenticates.

    `site` is your Datadog site — `datadoghq.com`, `datadoghq.eu`, `us3.datadoghq.com`, and so on.
    Getting it wrong is a 403 from the intake, not a routing error.

    `min_importance` picks a metric tier — `essential`, `recommended`, `extended`, `diagnostic`, or
    `all` — and each tier includes the ones below it. This is a cost control, and a sharper one than
    for most backends: Datadog bills per custom metric, so `all` is rarely what you want.

    `metric_endpoint` overrides the metrics intake URL the exporter derives from `site`. Leave it
    null unless you are routing through a proxy or PrivateLink — a hand-written endpoint that
    disagrees with `site` fails at the intake rather than at plan time. `logs_endpoint` has no
    effect: this input exports metrics only.
  EOT
  type = object({
    site            = optional(string, "datadoghq.com")
    min_importance  = optional(string, "essential")
    metric_endpoint = optional(string)
    logs_endpoint   = optional(string)
  })
  default = null

  validation {
    condition = var.datadog_metrics == null || contains(
      ["essential", "recommended", "extended", "diagnostic", "all"],
      try(var.datadog_metrics.min_importance, ""),
    )
    error_message = "datadog_metrics.min_importance must be one of: essential, recommended, extended, diagnostic, all."
  }
}

variable "datadog_api_key" {
  description = <<-EOT
    Datadog API key for `datadog_metrics`.

    Delivered as a Secret this module creates (`mzmon-alloy-gateway-env`), never through the Helm
    values — anything in `values` is readable with `helm get values` by anyone who can read the
    release Secret. The gateway reads it from the environment at startup.

    An app key is not needed and is not accepted here; the metrics intake authenticates with the API
    key alone.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

# Keep this type expression free of blank lines and comments: terraform-docs
# publishes it verbatim, and the docsite renders it inside a raw HTML block that
# a blank line would terminate.
variable "otlp_metrics" {
  description = <<-EOT
    Also export metrics to a generic OTLP endpoint from the Alloy gateway — Honeycomb, Grafana
    Cloud, or your own OpenTelemetry Collector. Null disables it; Thanos is unaffected either way.

    `url` is a `host[:port]` with **no** scheme; `https://` in it fails at gateway start. `protocol`
    selects the exporter: `grpc` for OTLP/gRPC, `http` for OTLP/HTTP.

    `min_importance` picks a metric tier — `essential`, `recommended`, `extended`, `diagnostic`, or
    `all` — and each tier includes the ones below it. Metered backends are the reason it defaults
    below `all` here.

    `auth_headers` sets **non-secret** request headers, such as Honeycomb's `x-honeycomb-dataset`.
    They render into the gateway's pipeline ConfigMap as literals, so put credentials in
    `otlp_auth_header_secrets` or `otlp_auth_bearer_token` instead — those reach the gateway through
    a Secret.
  EOT
  type = object({
    url            = string
    protocol       = optional(string, "grpc")
    compression    = optional(string)
    min_importance = optional(string, "recommended")
    auth_headers   = optional(map(string), {})
  })
  default = null

  validation {
    condition = var.otlp_metrics == null || contains(
      ["essential", "recommended", "extended", "diagnostic", "all"],
      try(var.otlp_metrics.min_importance, ""),
    )
    error_message = "otlp_metrics.min_importance must be one of: essential, recommended, extended, diagnostic, all."
  }

  validation {
    condition     = var.otlp_metrics == null || contains(["grpc", "http"], try(var.otlp_metrics.protocol, ""))
    error_message = "otlp_metrics.protocol must be grpc or http."
  }

  validation {
    condition     = var.otlp_metrics == null || !can(regex("://", try(var.otlp_metrics.url, "")))
    error_message = <<-EOT
      otlp_metrics.url must be a host[:port] with no scheme — "api.honeycomb.io", not
      "https://api.honeycomb.io".

      The exporter takes a bare endpoint and selects its transport from `protocol`. A scheme here is
      not rejected at render time; the gateway fails to dial the destination at startup.
    EOT
  }
}

variable "otlp_auth_header_secrets" {
  description = <<-EOT
    Secret request headers for `otlp_metrics`, as header name to value — Honeycomb's
    `x-honeycomb-team`, for instance. This is the API-key-header case, which is how most OTLP
    vendors authenticate.

    Each value is delivered as a Secret this module creates (`mzmon-alloy-gateway-env`) rather than
    through the Helm values, and the gateway reads it from the environment at startup. The module
    derives the variable name from the header (`x-honeycomb-team` becomes
    `GATEWAY_OTEL_DEST_HEADER_X_HONEYCOMB_TEAM`); nothing else depends on it.

    Non-secret headers belong in `otlp_metrics.auth_headers`, which renders them inline. The two
    compose into one header set. Cannot be combined with `otlp_auth_bearer_token`: the chart has one
    auth slot per OTLP destination.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false
  sensitive   = true
}

variable "otlp_auth_bearer_token" {
  description = <<-EOT
    Bearer token for `otlp_metrics`, for endpoints that take an `Authorization: Bearer` header
    rather than a vendor-specific one.

    Delivered as a Secret this module creates (`mzmon-alloy-gateway-env`) rather than through the
    Helm values. Cannot be combined with `otlp_auth_header_secrets` or `otlp_metrics.auth_headers`:
    the chart has one auth slot per OTLP destination.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

# Keep this type expression free of blank lines and comments: terraform-docs
# publishes it verbatim, and the docsite renders it inside a raw HTML block that
# a blank line would terminate.
variable "prometheus_remote_write" {
  description = <<-EOT
    Prometheus remote-write destinations for the Alloy gateway, keyed by name — Amazon Managed
    Prometheus, Grafana Cloud, Mimir, another Thanos. Empty leaves the chart's single bundled
    Thanos destination exactly as it is.

    The key names the destination and becomes its Alloy component label, so it must match
    `[a-zA-Z_][a-zA-Z0-9_]*` and appears in the gateway's own metrics. Two keys are special only by
    convention: `thanos` is the chart's built-in destination, so setting it here **retunes** that
    one rather than adding a second — which is how you drop the bundled backend to a cheaper tier,
    or turn it off with `enabled = false` while keeping another destination.

    Each destination gets its own remote-write component and its own upstream tier filter, so
    `min_importance` — `essential`, `recommended`, `extended`, `diagnostic`, or `all`, each
    including the ones below it — is genuinely per destination: a metered backend on `essential`
    never buffers the metrics it would only discard. Amazon Managed Prometheus bills per sample
    ingested and per active series, which is what that is for.

    `auth_type` is `none`, `sigv4`, `basicAuth`, or `bearer`. `sigv4` needs no credentials at
    all — the gateway signs with the IRSA identity from `gateway_service_account_annotations`. The
    other two take their credentials from `prometheus_remote_write_credentials`, which delivers
    them through a Secret rather than the Helm values.
  EOT
  type = map(object({
    url             = optional(string)
    enabled         = optional(bool, true)
    min_importance  = optional(string, "all")
    auth_type       = optional(string, "none")
    sigv4_region    = optional(string)
    sigv4_role_arn  = optional(string)
    external_labels = optional(map(string), {})
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for name, _ in var.prometheus_remote_write : can(regex("^[a-zA-Z_][a-zA-Z0-9_]*$", name))
    ])
    error_message = <<-EOT
      Every prometheus_remote_write key must match [a-zA-Z_][a-zA-Z0-9_]* — no dashes, dots, or
      leading digits.

      The key becomes an Alloy component label. A name Alloy cannot parse is not caught by
      `terraform validate`; the chart refuses to render, and a hand-written config would fail at
      gateway startup instead.
    EOT
  }

  validation {
    condition = alltrue([
      for name, _ in var.prometheus_remote_write : !contains(
        # `egress` and `destination` are names the chart reserves. The rest are
        # the other entries of the chart's `pipeline.destinations` map, which
        # this input shares: a key of the same name would merge into that
        # destination and turn it into a remote write.
        ["egress", "destination", "loki", "googleCloud", "datadog", "otlp"],
        name,
      )
    ])
    error_message = <<-EOT
      A prometheus_remote_write key may not be `egress` or `destination`, which the chart reserves,
      nor `loki`, `googleCloud`, `datadog`, or `otlp`, the other destinations on the chart's
      `pipeline.destinations` map. A key of the same name merges into that destination and turns it
      into a remote write.
    EOT
  }

  validation {
    condition = alltrue([
      for _, dest in var.prometheus_remote_write : contains(
        ["essential", "recommended", "extended", "diagnostic", "all"], dest.min_importance,
      )
    ])
    error_message = "prometheus_remote_write min_importance must be one of: essential, recommended, extended, diagnostic, all."
  }

  validation {
    condition = alltrue([
      for _, dest in var.prometheus_remote_write : contains(
        ["none", "sigv4", "basicAuth", "bearer"], dest.auth_type,
      )
    ])
    error_message = "prometheus_remote_write auth_type must be one of: none, sigv4, basicAuth, bearer."
  }

  validation {
    condition = alltrue([
      for name, dest in var.prometheus_remote_write :
      dest.url != null || name == "thanos" || dest.enabled == false
    ])
    error_message = <<-EOT
      Every enabled prometheus_remote_write destination needs a url, except `thanos`, which
      inherits the chart's in-cluster endpoint.

      A destination with no url renders a remote_write component whose endpoint resolves to the
      empty string. Alloy accepts that at load, so it surfaces only as writes failing once the
      gateway is running.
    EOT
  }

  validation {
    condition = alltrue([
      for _, dest in var.prometheus_remote_write :
      dest.url == null || can(regex("^https?://", dest.url))
    ])
    error_message = <<-EOT
      Every prometheus_remote_write url must carry an http:// or https:// scheme, and be the full
      remote-write path — for AMP that is
      "https://aps-workspaces.<region>.amazonaws.com/workspaces/<id>/api/v1/remote_write".

      Unlike otlp_metrics.url, which is a bare host, this one is a URL.
    EOT
  }
}

variable "prometheus_remote_write_credentials" {
  description = <<-EOT
    Credentials for `prometheus_remote_write` destinations whose `auth_type` is `basicAuth` or
    `bearer`, keyed by the same destination name.

    Delivered as a Secret this module creates (`mzmon-alloy-gateway-env`) rather than through the
    Helm values, which are readable with `helm get values` and land in Terraform state. The module
    derives the variable names from the destination name — `amp` becomes
    `GATEWAY_PROMETHEUS_DEST_AMP_USERNAME` and friends — and writes those same names into the
    chart's values, so the two cannot disagree.

    `sigv4` destinations need no entry here: they sign with the gateway pod's IRSA identity.
  EOT
  type = map(object({
    username     = optional(string)
    password     = optional(string)
    bearer_token = optional(string)
  }))
  default   = {}
  nullable  = false
  sensitive = true
}

variable "gateway_service_account_annotations" {
  description = <<-EOT
    Annotations for the Alloy gateway's ServiceAccount, for binding it to a cloud identity —
    `eks.amazonaws.com/role-arn` for IRSA, `iam.gke.io/gcp-service-account` for Workload Identity,
    `azure.workload.identity/client-id` for Azure workload identity. The last also labels the
    gateway pods `azure.workload.identity/use: "true"`, without which the Entra webhook injects
    nothing.

    Required by a `sigv4` remote-write destination, which has no other source of credentials.
    Merged with any annotations `object_storage` contributes, so both can be present.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false
}

# ==============================================================================
# Alerting
# ==============================================================================
# Two halves, as in the chart: which bundled rules install (`rules.*`), and where
# the alerts they raise are sent (`alerting.*`). Every attribute is optional and
# left out of the values when unset, so the chart's own defaults apply until a
# caller says otherwise. Receiver credentials never pass through either: they go
# into a Secret of their own through `alerting_receiver_secrets`.

# Keep this type expression free of blank lines and comments: terraform-docs
# renders it verbatim into the README's inputs table.
variable "alert_rules" {
  description = <<-EOT
    Which bundled alerting rules install, and how they are tuned. Maps onto the chart's `rules.*`;
    see Configuring Alerting in the docs for what each does.

    - `enabled` — install the bundled rules at all. The chart's default is `true`.
    - `capabilities` — what the deployment contains beyond what the chart derives, such as
      `crdb-dedicated` or `cilium`. A rule installs only where every capability it requires is
      present.
    - `selected` — alert names, rule-group names, or `"*"`, to install beyond the default set.
    - `disabled` — alert names never to install.
    - `overrides` — per alert, a `for_duration` (the rule's `for`) and `labels` to add or replace.
      An override never changes an expression. The usual reason for one is a cluster whose normal
      hydration takes longer than `cluster-hydration-stuck`'s hour.
    - `environment_namespaces` — where Materialize environments run. Null uses
      `materialize_instance_namespace`.
    - `excluded_namespaces` — namespaces no rule alerts on.
    - `infra_workloads` — the workloads each infrastructure tier holds (`core`, `important`,
      `nonessential`, `daemonset`). A tier given here replaces the chart's list for that tier.

    An unknown capability, alert or group name fails the Helm render, as does an override whose
    `for_duration` is not a duration.
  EOT
  type = object({
    enabled                = optional(bool)
    capabilities           = optional(list(string))
    selected               = optional(list(string))
    disabled               = optional(list(string))
    overrides              = optional(map(object({ for_duration = optional(string), labels = optional(map(string)) })))
    environment_namespaces = optional(list(string))
    excluded_namespaces    = optional(list(string))
    infra_workloads = optional(object({
      core         = optional(list(string))
      important    = optional(list(string))
      nonessential = optional(list(string))
      daemonset    = optional(list(string))
    }))
  })
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for name, o in coalesce(var.alert_rules.overrides, {}) :
      o.for_duration == null || can(regex("^([0-9]+(ms|s|m|h|d|w|y))+$", o.for_duration))
    ])
    error_message = "Every alert_rules.overrides[*].for_duration must be a Prometheus duration such as \"30m\", \"6h\" or \"0s\"."
  }
}

variable "alerting" {
  description = <<-EOT
    Where the bundled Alertmanager sends alerts. Maps onto the chart's `alerting.*`; see Alert
    Channels in the docs for worked examples.

    - `preset` — which severity-to-class mapping routes alerts: `critical-infrastructure`,
      `important` (the chart's default), `evaluation`, or a key of `presets`.
    - `presets` — severity-to-class mappings to add, or cells to change, keyed by preset name.
    - `unknown_severity` — the severity an alert with none, or an unknown one, is routed as.
    - `receivers` — notification receivers keyed by name, each with `class` (the class or list of
      classes it serves), `config` (an Alertmanager receiver, verbatim, without `name`) and optional
      `route` options. Empty means no alert reaches anybody.
    - `routes` — `root` for the top-level route's grouping and timing, and `extra` for routes ahead
      of the preset's severity routes, in Alertmanager's own format. Every bundled alert carries an
      `audience` label, `platform`, `workload` or `development`, which is the usual thing an extra
      route matches.
    - `inhibit_rules`, `time_intervals`, `global` — Alertmanager's own blocks, verbatim.
    - `templates` — notification templates keyed by file name, each ending in `.tmpl`.
    - `default_templates` — make the chart's notification templates every receiver's default (the
      chart's default is on): a readable subject and Slack body, and links into Grafana.
    - `grafana_url` — the address people open Grafana at, for those links. Null derives it from
      Grafana's `root_url`, which is unset unless `additional_values` exposes Grafana.

    The Alertmanager-native parts are typed `any` and passed through as written, so every
    integration Alertmanager documents works without a module release.

    **Credentials never belong here.** Reference them with a receiver field's `_file` variant —
    `api_url_file`, `routing_key_file`, `credentials_file` — at
    `/etc/alertmanager/secrets/alertmanager-receivers/<key>`, and supply `<key>` through
    `alerting_receiver_secrets`. The chart fails the render on an inline credential.
  EOT
  type = object({
    preset            = optional(string)
    presets           = optional(map(map(string)))
    unknown_severity  = optional(string)
    receivers         = optional(any)
    routes            = optional(object({ root = optional(any), extra = optional(any) }))
    inhibit_rules     = optional(any)
    time_intervals    = optional(any)
    templates         = optional(map(string))
    default_templates = optional(bool)
    grafana_url       = optional(string)
    global            = optional(any)
  })
  default  = {}
  nullable = false

  validation {
    condition = (
      var.alerting.preset == null
      || contains(concat(["critical-infrastructure", "important", "evaluation"], keys(coalesce(var.alerting.presets, {}))), coalesce(var.alerting.preset, "important"))
    )
    error_message = "alerting.preset must be critical-infrastructure, important, evaluation, or a key of alerting.presets."
  }

  validation {
    condition = alltrue([
      for name, _ in coalesce(var.alerting.templates, {}) : endswith(name, ".tmpl")
    ])
    error_message = "Every alerting.templates key must end in .tmpl; Alertmanager loads only those."
  }

  validation {
    condition     = var.alerting.grafana_url == null || can(regex("^https?://[^/]", coalesce(var.alerting.grafana_url, "-")))
    error_message = "alerting.grafana_url must be an absolute http:// or https:// URL: the address people open Grafana at."
  }
}

variable "alerting_receiver_secrets" {
  description = <<-EOT
    Receiver credentials, keyed by file name: a Slack webhook URL, a PagerDuty routing key, an
    Opsgenie API key. Each becomes a key of the `alertmanager-receivers` Secret, which the chart
    mounts at `/etc/alertmanager/secrets/alertmanager-receivers/`, so a receiver reads one as
    `/etc/alertmanager/secrets/alertmanager-receivers/<key>`.

    Delivered as a Secret this module creates, never through the Helm values: anything in `values`
    is readable with `helm get values` by anyone who can read the release Secret. Alertmanager
    re-reads a credential file on every send, so rotating one needs no restart.

    Empty creates no Secret, which is right when External Secrets Operator, Vault or a CSI driver
    owns `alertmanager-receivers` instead. When it is set, every path under that mount the
    receivers reference has to name one of these keys, or the plan fails.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false
  sensitive   = true
}

variable "alertmanager_namespace" {
  description = <<-EOT
    Namespace the Alertmanager pods run in, which is where `alerting_receiver_secrets` is created.
    Null uses `namespace`.

    Set it to `alertmanager` under the chart's `split-namespace` profile, which moves Alertmanager
    there. Not inferred: the module cannot see where an `additional_values` override put it. The
    namespace has to exist before apply.
  EOT
  type        = string
  default     = null
}

# ==============================================================================
# Grafana
# ==============================================================================

variable "grafana_admin_password" {
  description = "Grafana admin password. Generated when null. Supplied to Grafana as a Secret this module owns, rather than letting the bundled chart mint one — the chart's own generation does not survive upgrades."
  type        = string
  default     = null
  sensitive   = true
}

variable "grafana_admin_user" {
  description = "Grafana admin username."
  type        = string
  default     = "admin"
  nullable    = false
}

# Grafana keeps its own state — users, service accounts and tokens, annotations,
# dashboard versions and permissions, preferences, and alert-rule state — in a
# database separate from the observability data in Thanos and Loki. The chart
# default is SQLite on an `emptyDir`, which loses all of it on every restart.
#
# These variables point it at PostgreSQL instead. They are the Terraform
# equivalent of the chart's `grafana-postgres` profile, minus the replica count:
# raising `grafana.replicas` is a cost decision, so it stays with the caller
# through `additional_values`. Durability across restarts does not need it.
#
# The database and an owning user are the caller's to provision. Grafana runs
# its own schema migrations at startup, so a read/write-only grant fails the
# migration.

variable "grafana_database_host" {
  description = "Hostname of the PostgreSQL database backing Grafana's own state. Null (the default) leaves Grafana on SQLite, where everything created through the UI is lost on every restart. Host only — the port is `grafana_database_port`."
  type        = string
  default     = null
}

variable "grafana_database_port" {
  description = "Port for `grafana_database_host`."
  type        = number
  default     = 5432
  nullable    = false
}

variable "grafana_database_name" {
  description = "Name of the database Grafana owns."
  type        = string
  default     = "grafana"
  nullable    = false
}

variable "grafana_database_user" {
  description = "Database user Grafana connects as. Must own `grafana_database_name`, because Grafana runs schema migrations at startup."
  type        = string
  default     = "grafana"
  nullable    = false
}

variable "grafana_database_ssl_mode" {
  description = <<-EOT
    libpq SSL mode for the Grafana database connection.

    `require` encrypts but does not authenticate the server. `verify-full` also authenticates it
    and is the better choice — but it needs a CA bundle on disk, which this module does not mount:
    supply `grafana.ini.database.ca_cert_path` and the matching `grafana.extraSecretMounts` through
    `additional_values` when you use it.
  EOT
  type        = string
  default     = "require"
  nullable    = false

  validation {
    condition     = contains(["disable", "require", "verify-ca", "verify-full"], var.grafana_database_ssl_mode)
    error_message = "grafana_database_ssl_mode must be one of: disable, require, verify-ca, verify-full."
  }
}

variable "grafana_database_password" {
  description = <<-EOT
    Password for `grafana_database_user`, supplied to Grafana as a Secret this module owns and read
    from a mounted file rather than the environment.

    Never inlined into `grafana.ini`, which renders into a ConfigMap.

    Null when the connection needs no password — a Cloud SQL Auth Proxy sidecar with
    `--auto-iam-authn`, or a `trust`/peer-authenticated database. Note that IAM database
    authentication *without* a proxy does not work: Grafana reads its password once at startup and
    has no refresh hook, so the first reconnect after the token expires fails.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

# The two below exist because Terraform decides how many of a resource to create
# *before* it knows any value that resource's creation depends on. A wrapper
# module that provisions the database in the same apply hands `..._host` an RDS
# endpoint and `..._password` a generated secret, and neither is knowable at plan
# time — so inferring "is there a database" from them fails the plan outright
# with "Invalid count argument", rather than degrading.
#
# Leave both null when the values are literals; the inference is correct there and
# a direct caller never has to think about it. A wrapper sets them explicitly from
# its own plan-time-known intent.

variable "grafana_database_enabled" {
  description = <<-EOT
    Whether to point Grafana at PostgreSQL at all.

    Null infers it from `grafana_database_host`, which is right whenever that host is a literal. Set
    it explicitly when the host is computed from a resource created in the same apply.
  EOT
  type        = bool
  default     = null
}

variable "grafana_database_manage_password_secret" {
  description = <<-EOT
    Whether this module creates the Secret holding the database password, and references it from
    `grafana.ini` with `$__file{}`.

    Null infers it from `grafana_database_password`. Set it explicitly when that password is
    generated in the same apply.

    False is not a way to supply the password by another route: it means no Secret and no
    `$__file{}` reference at all, so a connection that needs one has to get both from
    `additional_values`. That is also the shape for a genuinely passwordless connection — a Cloud
    SQL Auth Proxy sidecar, or peer authentication.
  EOT
  type        = bool
  default     = null
}

# ==============================================================================
# External dependencies
# ==============================================================================
# The databases a Materialize deployment cannot run without: which of them is
# the metadata (consensus) database, and the postgres-exporter that reads them
# from the inside. A provider pull is configured through `additional_values`;
# what it watches is named here only so the recording rules can tell the
# metadata database from Grafana's.

# Keep this type expression free of blank lines and comments: terraform-docs
# renders it verbatim into the README's inputs table.
variable "metadata_databases" {
  description = <<-EOT
    The metadata databases a cloud provider pull watches, by flavor and the provider's name for
    them. Each becomes an `externalDependencies.consensus` entry, so the `ext:consensus_*`
    recording rules read that database and no other the pull also watches, such as Grafana's.

    `flavor` is `rds` (the DB instance identifier), `cloudsql` (the instance name, without the
    project) or `azure-postgres` (the flexible server name). A postgres-exporter target is declared
    with its own `metadata_database` flag instead.
  EOT
  type = list(object({
    flavor      = string
    resource_id = string
  }))
  default  = []
  nullable = false

  validation {
    condition     = alltrue([for d in var.metadata_databases : contains(["rds", "cloudsql", "azure-postgres"], d.flavor)])
    error_message = "metadata_databases[*].flavor must be one of rds, cloudsql, azure-postgres. Declare a postgres-exporter target with its metadata_database flag."
  }

  validation {
    condition     = alltrue([for d in var.metadata_databases : can(regex("^[a-zA-Z0-9]([-a-zA-Z0-9]*[a-zA-Z0-9])?$", d.resource_id))])
    error_message = "metadata_databases[*].resource_id is the provider's name for the database: letters, digits and hyphens."
  }
}

variable "enable_postgres_exporter" {
  description = <<-EOT
    Run the chart's postgres-exporter, which reads each PostgreSQL database it watches from the
    inside: connections against the ceiling, transaction-ID age, vacuum, and the size of every
    database on the instance.

    It watches every `postgres_exporter_targets` entry, and Grafana's own database whenever this
    module configures one with a password, as a target named `grafana`. Grafana's connects to the
    `postgres` database rather than `grafana_database_name`, because Grafana's own tables would add
    thousands of per-table series that no panel reads.

    Each target's credentials go into a Secret this module creates, `postgres-exporter`, never into
    the Helm values. The role each target connects as needs `pg_monitor` to see other roles'
    sessions; see the PostgreSQL exporter page.
  EOT
  type        = bool
  default     = false
  nullable    = false
}

# Keep this type expression free of blank lines and comments: terraform-docs
# renders it verbatim into the README's inputs table.
variable "postgres_exporter_targets" {
  description = <<-EOT
    Databases for the postgres-exporter to watch, beside Grafana's. Ignored unless
    `enable_postgres_exporter` is true.

    `name` becomes the target's `target` label and keys its password in
    `postgres_exporter_passwords`. `database` is the one the connection opens, and per-table
    statistics come from it alone; everything instance-wide covers every database on the
    instance. Point it at the metadata database's own database (`materialize` in the shipped
    examples), and leave it at `postgres` for anything whose tables you do not need.

    `metadata_database = true` declares the target a metadata database, which is what the
    `postgres` recording-rule adapter reads.
  EOT
  type = list(object({
    name              = string
    host              = string
    port              = optional(number, 5432)
    database          = optional(string, "postgres")
    user              = string
    ssl_mode          = optional(string, "require")
    metadata_database = optional(bool, false)
  }))
  default  = []
  nullable = false

  validation {
    condition     = alltrue([for t in var.postgres_exporter_targets : can(regex("^[a-zA-Z0-9]([-a-zA-Z0-9]*[a-zA-Z0-9])?$", t.name))])
    error_message = "postgres_exporter_targets[*].name is letters, digits and hyphens: it becomes a label and lands inside the recording rules' PromQL."
  }

  validation {
    condition     = length(distinct([for t in var.postgres_exporter_targets : lower(t.name)])) == length(var.postgres_exporter_targets)
    error_message = "postgres_exporter_targets[*].name must be unique, ignoring case: the recording rules match names case-insensitively."
  }

  validation {
    condition     = alltrue([for t in var.postgres_exporter_targets : t.port >= 1 && t.port <= 65535])
    error_message = "postgres_exporter_targets[*].port must be a port number."
  }

  validation {
    condition     = alltrue([for t in var.postgres_exporter_targets : can(regex("^[^/?#&=\\s]+$", t.database))])
    error_message = "postgres_exporter_targets[*].database is a database name, and may not contain whitespace or any of / ? # & =."
  }

  validation {
    condition     = alltrue([for t in var.postgres_exporter_targets : contains(["disable", "allow", "prefer", "require", "verify-ca", "verify-full"], t.ssl_mode)])
    error_message = "postgres_exporter_targets[*].ssl_mode must be a libpq sslmode: disable, allow, prefer, require, verify-ca or verify-full."
  }
}

variable "postgres_exporter_passwords" {
  description = <<-EOT
    The password for each `postgres_exporter_targets` entry, keyed by its `name`. Written into the
    exporter's Secret and nowhere else. Every target needs a non-empty one: the exporter refuses a
    target whose credentials have no password. Grafana's always comes from
    `grafana_database_password`, and a `grafana` entry here is ignored.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false
  sensitive   = true
}

# ==============================================================================
# Images
# ==============================================================================
# The Terraform equivalents of the chart's `profiles/registry/` overlays. Each
# reads its overlay from the chart directory and fills in the placeholders; see
# images.tf.

variable "image_registries" {
  description = <<-EOT
    Where to pull images from, keyed by the registry the chart names for them. Each value replaces
    its key at the front of every image reference, so it's a registry host with an optional path,
    such as `registry.example.com/dockerhub`. A registry you leave out keeps its images where they
    are.

    The chart's default images come from `docker.io`, `quay.io`, `ghcr.io`, and `registry.k8s.io`.
    The repository path and the tag carry over unchanged, so the target has to serve the same
    paths: a pull-through cache or a mirror with one project per upstream registry. For a mirror
    that serves every upstream under one path, give all of them the same value.

    With `hardened_images` set, the mapping also applies to the registry that vendor's images come
    from: `cgr.dev` for Chainguard, `docker.io` for Docker Hardened Images.

    This is the chart's `profiles/registry/mirror.values.yaml`. If your nodes already redirect
    pulls, through containerd's `hosts.toml` or an OpenShift `ImageDigestMirrorSet`, leave this
    empty, because a rewritten reference bypasses that redirect.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([
      for host in keys(var.image_registries) :
      contains(["docker.io", "quay.io", "ghcr.io", "registry.k8s.io", "cgr.dev"], host)
    ])
    error_message = "image_registries keys must be registries the chart pulls from: docker.io, quay.io, ghcr.io, registry.k8s.io, or cgr.dev."
  }

  validation {
    condition = alltrue([
      for target in values(var.image_registries) :
      can(regex("^[^\\s/:]+(:[0-9]+)?(/[^\\s/]+)*$", target))
    ])
    error_message = "image_registries values must be a registry host with an optional port and path, with no scheme and no trailing slash, such as registry.example.com/dockerhub."
  }
}

# Keep this type expression free of blank lines and comments: terraform-docs
# publishes it verbatim, and the docsite renders it inside a raw HTML block that
# a blank line would terminate.
variable "hardened_images" {
  description = <<-EOT
    Run a hardened-image vendor's builds in place of the upstream images. Null keeps the upstream
    images.

    | `vendor` | Images | `organization` |
    |---|---|---|
    | `chainguard` | `cgr.dev/ORGANIZATION/IMAGE` | Your Chainguard organization |
    | `docker-hardened-images` | `docker.io/ORGANIZATION/dhi-IMAGE` | The Docker Hub organization you mirror Docker Hardened Images into |

    Both registries need credentials, so set `image_pull_secrets` too.

    Each vendor is one of the chart's `profiles/registry/` overlays, and the overlay's comments
    list what to check before you roll it out. Alloy stays on the Materialize build, because the
    pipelines need its custom components. A hardened image runs as the user its vendor chose,
    which can differ from the user a subchart's `securityContext` names.

    Tags don't always carry over from the upstream image. The Chainguard overlay names a release
    line for each image, such as `v0.42`, because Chainguard keeps only the newest patch of a
    line. Those tags float to each new patch. The Docker Hardened Images overlay keeps the chart's
    tags and restates the ones it can. To set a tag yourself, use `additional_values`.
  EOT
  type = object({
    vendor       = string
    organization = string
  })
  default = null

  validation {
    condition     = var.hardened_images == null || contains(["chainguard", "docker-hardened-images"], try(var.hardened_images.vendor, ""))
    error_message = "hardened_images.vendor must be one of: chainguard, docker-hardened-images."
  }

  validation {
    condition     = var.hardened_images == null || can(regex("^[A-Za-z0-9][A-Za-z0-9._/-]*$", try(var.hardened_images.organization, "")))
    error_message = "hardened_images.organization must be the organization's name as it appears in an image reference."
  }
}

variable "image_pull_secrets" {
  description = <<-EOT
    Names of `kubernetes.io/dockerconfigjson` Secrets to put on every pod the chart renders, for a
    registry that needs credentials.

    The module doesn't create the Secrets. Each one has to exist in every namespace the stack runs
    in before the apply: `namespace`, plus each namespace the chart's `split-namespace` profile
    adds.

    This is the chart's `profiles/registry/pull-secret.values.yaml`. No single Helm global reaches
    every subchart, so the module sets each key that one of them reads. The `Grafana` resource
    that `connections.grafana.mode: operator` renders isn't covered: put `imagePullSecrets` in the
    pod template of its `connections.grafana.operator.spec`.
  EOT
  type        = list(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for name in var.image_pull_secrets : can(regex("^[a-z0-9]([-a-z0-9.]*[a-z0-9])?$", name))])
    error_message = "image_pull_secrets entries must be Secret names: lowercase letters, digits, hyphens, and dots."
  }
}

# ==============================================================================
# Escape hatch
# ==============================================================================

variable "node_selector" {
  description = <<-EOT
    Node selector for the centralized monitoring workloads.

    Not applied to the Alloy agent: it is a DaemonSet that must reach every node to collect logs
    and node metrics, so constraining it to a workload pool would silently stop collection
    everywhere else.
  EOT
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "storage_class" {
  description = <<-EOT
    StorageClass for the PVC-backed workloads. Null uses the cluster default.

    Four are PVC-backed by default: Alertmanager, the Loki ruler, and the Thanos Store Gateway and
    Compactor. Loki's ingesters and Thanos Receive use node-local `emptyDir` by design — durability
    is the replication factor there, and a volume would pin them to one availability zone. The
    Thanos ruler runs stateless and holds only a remote-write WAL. The class is still fanned out to
    Receive and to the ruler so that re-enabling their persistence picks the class up rather than
    silently missing it.

    Required where the default class cannot serve the nodes: GCP's C4 and N4 families take only
    Hyperdisk, and every Persistent Disk class fails to attach with `pd-balanced disk type cannot
    be used by <machine-type>`.

    Changing it on an existing install does not move the volumes. `volumeClaimTemplates` are
    immutable, so the old PVCs must be deleted first — discarding their contents.
  EOT
  type        = string
  default     = null
}

variable "min_zones" {
  description = <<-EOT
    Number of availability zones the node pool can actually launch in, used to adjust the hard zone
    spread on Thanos Receive, Loki's ingesters and Alertmanager. Null leaves the chart's defaults
    alone, which assume two or more zones and is correct for every managed cloud default.

    Set this when that assumption does not hold, because the chart's constraints fail closed rather
    than degrading:

      * `0` — no node carries a `topology.kubernetes.io/zone` label. Common on `kind` and on many
        on-premises distributions. The hard constraints are dropped; the soft host spread stays.
      * `1` — a single zone. `minDomains` becomes 1, which is satisfiable now and turns into real
        protection the day a second zone appears.
      * `2` or more — `minDomains` is set to the real count, which is stricter than the chart's
        floor of 2 whenever you have more zones than that.

    Leaving this null on a cluster with fewer than two zones leaves those pods **Pending forever**
    rather than unbalanced: below `minDomains` Kubernetes treats the global minimum as 0, so one
    zone holding every replica computes a skew equal to the replica count. One zone is exactly as
    broken as none. Alertmanager's rule sets no `minDomains`, so it survives one zone and breaks
    only at zero.
  EOT
  type        = number
  default     = null

  validation {
    condition     = var.min_zones == null || var.min_zones >= 0
    error_message = "min_zones must be null or a non-negative number."
  }
}

variable "tolerations" {
  description = "Tolerations for the monitoring workloads, including the Alloy agent DaemonSet — tolerations widen where a pod may run, which is what a DaemonSet wants."
  type = list(object({
    key      = optional(string)
    operator = optional(string, "Equal")
    value    = optional(string)
    effect   = optional(string)
  }))
  default  = []
  nullable = false
}

variable "secret_filter" {
  description = <<-EOT
    What the gateway's secret filter does with log lines. Sets the chart's
    `pipeline.logging.secretFilter.mode`.

    | Value | Effect |
    |---|---|
    | `off` | Lines are stored as they arrive |
    | `shadow` | A copy of every line is scanned, and only the lines the filter would have redacted are stored, already redacted, with the label `secretfilter="shadow"`. Nothing else that's stored changes |
    | `on` | Every line is scanned, and each credential found is replaced with `<redacted:RULE_ID>` before the line is stored |

    `shadow` and `on` each cost a scan of every log line the gateway handles.
    Run `shadow` first, to see what the rules would replace in your logs. The
    filter is an extra layer of protection, not the control: configure each
    component not to log credentials in the first place.

    At the chart's `diagnostics` call-home level, which sends logs to
    Materialize, the filter is on whatever this input says.
  EOT
  # TODO(DEP-313): default to `on` alongside the chart, once shadow mode has run on real logs.
  type     = string
  default  = "off"
  nullable = false

  validation {
    condition     = contains(["off", "shadow", "on"], var.secret_filter)
    error_message = "secret_filter must be one of: off, shadow, on."
  }
}

variable "additional_values" {
  description = <<-EOT
    Raw YAML documents appended to the Helm values, in order, after everything this module computes.
    Later documents win, so anything here overrides the module's opinion.

    This is the supported way to reach chart settings the module does not model — including
    scheduling (node selectors, tolerations) and Grafana ingress, neither of which the module
    surfaces yet. See the README.

    Each element is one YAML document. `.tfvars` is HCL, so an indented heredoc is the readable way
    to write one — `<<-YAML` strips the common leading indent, and `$${...}` escapes a literal `$`
    ahead of a brace. The marker is arbitrary; `YAML` rather than the usual `EOT` only because this
    description is itself a heredoc:

    ```hcl
    additional_values = [
      <<-YAML
        grafana:
          ingress:
            enabled: true
            hosts: ["grafana.example.com"]
      YAML
    ]
    ```
  EOT
  type        = list(string)
  default     = []
  nullable    = false

  # Caught here rather than at `helm install`, which reports a parse failure
  # against the merged result and names neither the document nor the caller. The
  # module already parses these in config_hash.tf, where a malformed one falls
  # back to hashing the raw string — so without this check a mis-indented
  # document is accepted all the way to the cluster.
  validation {
    condition = alltrue([for doc in var.additional_values : can(yamldecode(doc))])
    error_message = format(
      "additional_values must contain valid YAML. Could not parse element(s): %s.",
      join(", ", [
        for i, doc in var.additional_values : tostring(i) if !can(yamldecode(doc))
      ]),
    )
  }
}

# ==============================================================================
# Certificates
# ==============================================================================
# The variable names and types mirror `materialize-instance` in
# materialize-terraform-self-managed deliberately: an operator who has configured
# certificates for their Materialize instance should not have to learn a second
# vocabulary to configure them for the monitoring stack, and the two are usually
# pointed at the same issuers by the same wrapper.
#
# `object({ name, kind })` with no `group` matches that module. cert-manager's
# `issuerRef.group` is always `cert-manager.io` for `Issuer` / `ClusterIssuer`,
# and an external issuer is still referenced through one of those kinds — so the
# field buys nothing and would be one more thing to keep in step. The chart
# accepts it; this module does not surface it.

variable "certificates_enabled" {
  description = <<-EOT
    Render cert-manager `Certificate` resources for in-cluster TLS.

    **Requires cert-manager to already be installed**, with its CRDs present.
    This module does not install it — the same shared-responsibility split as
    buckets and workload identity — so with the flag on and cert-manager absent
    the apply fails on an unknown `cert-manager.io/v1` kind.

    Off by default rather than on. The design calls for the Terraform path to be
    secure by default, and that becomes safe once a wrapper that installs
    cert-manager owns the default; flipping it here today would break every
    existing consumer's next apply.

    Issuing certificates does not turn TLS on anywhere — `var.internal_tls` is
    what moves the hops off plaintext, and it needs this. The two are separate
    because a component only leaves plaintext once its renewal behaviour is
    proven, so the material exists before every hop is ready to use it.
  EOT
  type        = bool
  default     = false
  nullable    = false
}

variable "internal_tls" {
  description = <<-EOT
    How far the in-cluster hops move off plaintext. Requires
    `certificates_enabled`, which is what issues the material these settings
    point at.

    The stages are the chart's own `profiles/mtls*.values.yaml`, composed in
    order, and they exist because Kubernetes does not order a server's rollout
    against its clients'. On a **fresh install** there is nothing to strand, so
    go straight to `authenticate`. On a **running stack** step through
    `present` first, or on any hop where the server pod happens to roll before
    the writers, ingestion stops until they catch up — which on a busy pipeline
    is data loss rather than latency.

    | Value | Profiles | State |
    |---|---|---|
    | `off` | none | plaintext everywhere |
    | `encrypt` | `mtls` | servers serve TLS, clients verify them; no client certificates anywhere |
    | `present` | `+ mtls-phase2` | clients also present a certificate; servers still serve anyone. **A way-station, not a destination** — nothing is rejected on the Thanos hop, and only a wrong-CA certificate is on the Loki one |
    | `authenticate` | `+ mtls-phase3` | servers require a client certificate from their CA |

    `authenticate` is authentication, not authorization: none of these components
    can express "this identity may write and that one may not", so the size of
    the trust domain is the security property. That is the argument for leaving
    `issuer_ref` null and letting the chart bootstrap a root scoped to this
    release.

    Two ports stop short of `authenticate` by nature rather than by choice, and
    the chart refuses to configure them otherwise: Loki's HTTP port and
    Alertmanager's API port are probed by the kubelet, and a `httpGet` probe has
    no field for a client certificate, so their terminal state is `present`.
    The Loki gateway's listener stops at `present` for the same reason. Grafana's
    datasources verify the backend, and from `present` they present a certificate
    to Alertmanager and to the Loki gateway; the Thanos datasource presents none.
  EOT
  type        = string
  default     = "off"
  nullable    = false

  validation {
    condition     = contains(["off", "encrypt", "present", "authenticate"], var.internal_tls)
    error_message = "internal_tls must be one of: off, encrypt, present, authenticate."
  }

  validation {
    # Caught here rather than at render because the failure is otherwise a
    # crash loop: the profiles mount `/etc/mzmon/tls` from Secrets that only
    # `certificates_enabled` creates, and Loki exits at startup when the cert
    # file it was told to serve is not there.
    condition     = var.internal_tls == "off" || var.certificates_enabled
    error_message = "internal_tls is set but certificates_enabled is false, so nothing issues the material the TLS settings point at. Turn certificates on, or supply the Secrets yourself through additional_values and leave this off."
  }
}

variable "issuer_ref" {
  description = <<-EOT
    Default cert-manager (Cluster)Issuer used for the monitoring stack's TLS
    certificates. Used for both the external (browser-facing) certificate and
    the internal ones unless overridden by `var.internal_issuer_ref`.

    Leave null with `certificates_enabled` on and the chart bootstraps a
    self-signed root of its own, scoped to this release — which is the
    recommended shape rather than a fallback. None of the receiving components
    here implement per-client authorization, so "signed by the CA we trust" is
    the entire authorization decision; an issuer shared with every workload in
    the cluster reduces that to "has any certificate".
  EOT
  type = object({
    name = string
    kind = string
    # Defaulted rather than required, because every in-tree issuer is
    # `cert-manager.io` and making callers restate it would be noise. It has to
    # exist, though: an external issuer — AWS Private CA
    # (`awspca.cert-manager.io`), Google CAS (`cas-issuer.jetstack.io`) — lives
    # in its own API group, and cert-manager resolves `issuerRef` by group as
    # well as kind. Hardcoding the default group made those unreachable through
    # Terraform even though the chart has always taken the field.
    group = optional(string, "cert-manager.io")
  })
  default = null
}

variable "internal_issuer_ref" {
  description = <<-EOT
    Optional override for the issuer signing cluster-internal certificates
    (those carrying `*.svc.<cluster domain>` SANs).

    Required when `var.issuer_ref` points at a public ACME issuer such as Let's
    Encrypt, since a public CA cannot sign in-cluster names. When null,
    `var.issuer_ref` is used for both.

    Under the chart's `split-namespace` layout this must be a `ClusterIssuer`: a
    namespaced `Issuer` signs only for its own namespace, and the components are
    spread across several. The chart refuses that combination at render time.
  EOT
  type = object({
    name = string
    kind = string
    # Defaulted rather than required, because every in-tree issuer is
    # `cert-manager.io` and making callers restate it would be noise. It has to
    # exist, though: an external issuer — AWS Private CA
    # (`awspca.cert-manager.io`), Google CAS (`cas-issuer.jetstack.io`) — lives
    # in its own API group, and cert-manager resolves `issuerRef` by group as
    # well as kind. Hardcoding the default group made those unreachable through
    # Terraform even though the chart has always taken the field.
    group = optional(string, "cert-manager.io")
  })
  default = null
}

variable "grafana_external_dns_names" {
  description = <<-EOT
    Public DNS names to put on a browser-facing certificate for Grafana, issued
    from `var.issuer_ref`.

    Only needed behind an **L4** load balancer, which passes TCP through and
    leaves TLS to terminate at the pod, so the material has to exist in the
    cluster. An L7 load balancer terminating with a cloud-managed certificate
    (ACM, Google Certificate Manager, Azure Key Vault) attaches it by ARN or
    resource ID and the key never enters the cluster — for that shape leave this
    empty and pass the annotation through `grafana.service.annotations` in
    `additional_values`.

    With the certificate issued, Grafana serves HTTPS from it, as the chart's
    `grafana-https` profile sets up. The module mounts the Secret, sets
    `grafana.ini.server.protocol` to `https`, `root_url` to the first name, and
    `cookie_secure`, and moves the Service to port 443. The probes and the
    ServiceMonitor switch to HTTPS, and the scrape verifies the certificate
    against the first name and the system's public roots. grafana-operator
    dials the in-cluster Service without verifying, because the certificate
    doesn't name it. For a private `var.issuer_ref`, set
    `grafana.serviceMonitor.tlsConfig.ca` to its CA in `additional_values`.

    Setting this with no `var.issuer_ref` issues nothing, and the render says so.
    To serve a certificate you already hold, set
    `var.grafana_external_tls_secret_name` as well.
  EOT
  type        = list(string)
  default     = []
  nullable    = false
}

variable "grafana_external_tls_secret_name" {
  description = <<-EOT
    Name of an existing Secret in Grafana's namespace that holds Grafana's
    browser-facing certificate as `tls.crt` and `tls.key` (a `kubernetes.io/tls`
    Secret).

    Use it when something other than this release's cert-manager owns the
    certificate, such as a wildcard that another system issues and delivers to
    the cluster. Grafana serves HTTPS from it exactly as it does from a
    certificate issued through `var.issuer_ref`, and the module requests no
    browser-facing certificate of its own. `var.issuer_ref` then only signs the
    internal certificates, and only when `var.internal_issuer_ref` is null. This
    works with `var.certificates_enabled` off.

    `var.grafana_external_dns_names` is still required. The certificate must
    cover its first name, which becomes `root_url` and the name the scrape
    verifies.

    The scrape verifies the certificate against the system's public roots. If
    a private CA issued it, as is common for a certificate another system
    delivers, set `grafana.serviceMonitor.tlsConfig.ca` to that CA in
    `additional_values`, or every scrape of Grafana fails.

    Grafana re-reads the certificate files hourly, so a renewed certificate is
    served within about an hour of the Secret changing, without a restart.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.grafana_external_tls_secret_name != ""
    error_message = "grafana_external_tls_secret_name must not be empty; use null to leave it unset."
  }
}

variable "certificate_duration" {
  description = <<-EOT
    Lifetime of each issued certificate, as a Go duration (e.g. `2160h`). Null
    keeps the chart's default of 90 days.

    Keep `certificate_renew_before` well under this — a third or less.
    cert-manager renews at `duration - renewBefore`, so a value close to
    `duration` renews continuously; on a small cluster that has been observed to
    livelock the controller, after which it stops renewing and reports
    certificates as healthy while they expire.
  EOT
  type        = string
  default     = null
}

variable "certificate_renew_before" {
  description = "How long before expiry cert-manager renews, as a Go duration (e.g. `720h`). Null keeps the chart's default of 30 days. See the warning on `certificate_duration`."
  type        = string
  default     = null
}
