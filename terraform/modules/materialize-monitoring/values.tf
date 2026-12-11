# Values composition.
#
# The Helm provider merges `values` in order, later documents winning. The order
# here is deliberate:
#
#   1. wiring      — what only Terraform knows (namespaces, buckets, identity)
#   2. sizing      — the chart's own profile files, read from this repository
#   3. additional  — the caller's raw YAML, last, so it always wins
#
# Keeping the caller last is what makes the escape hatch real: any chart setting
# is reachable without a module release.

locals {
  # ----------------------------------------------------------------------------
  # Sizing profiles
  # ----------------------------------------------------------------------------
  # Read straight from the chart directory, so a profile and the chart version
  # that ships it can never disagree. `medium` is the chart's own defaults and
  # therefore has no files. A component with no profile at a tier keeps the
  # chart default (there is no `alloy-gateway-small`).
  #
  # This depends on the whole repository being present alongside the module.
  # It is with the two supported source forms — a git source clones the repo,
  # and a `./`-relative local path is used in place. It is NOT with an
  # *absolute* local path, which Terraform copies into `.terraform/modules/`
  # on its own, leaving `charts/` behind. `helm_release.monitoring` carries a
  # precondition for that case, because silently dropping the sizing profile
  # is a far worse failure than refusing to plan.
  chart_dir      = "${path.module}/../../../charts/materialize-monitoring"
  crds_chart_dir = "${path.module}/../../../charts/materialize-monitoring-crds"
  profile_dir    = "${local.chart_dir}/profiles"

  # The three dashboards charts, one per Grafana folder, keyed by what they
  # carry. Each key's release is `mzmon-dashboards` plus the chart's suffix.
  dashboards_chart_dirs = {
    environment = "${path.module}/../../../charts/materialize-monitoring-dashboards"
    infra       = "${path.module}/../../../charts/materialize-monitoring-dashboards-infra"
    meta        = "${path.module}/../../../charts/materialize-monitoring-dashboards-meta"
  }

  # Version comes from the chart itself unless the caller pins one. This is what
  # makes "the module ref names the chart version" structurally true rather than
  # a convention someone has to remember on every bump.
  chart_version      = coalesce(var.chart_version, yamldecode(file("${local.chart_dir}/Chart.yaml")).version)
  crds_chart_version = coalesce(var.crds_chart_version, yamldecode(file("${local.crds_chart_dir}/Chart.yaml")).version)
  # The dashboards charts share one version stream, so one pin covers all three.
  dashboards_chart_versions = {
    for key, dir in local.dashboards_chart_dirs :
    key => coalesce(var.dashboards_chart_version, yamldecode(file("${dir}/Chart.yaml")).version)
  }

  # The tier's Loki profile is the sentinel: it ships with every version of the
  # chart, so its absence means the chart directory is unreachable rather than
  # that the profile has not been written yet.
  required_profile = var.sizing == "medium" ? null : "${local.profile_dir}/loki-${var.sizing}.values.yaml"

  candidate_profiles = var.sizing == "medium" ? [] : [
    "${local.profile_dir}/loki-${var.sizing}.values.yaml",
    "${local.profile_dir}/thanos-${var.sizing}.values.yaml",
    "${local.profile_dir}/alloy-gateway-${var.sizing}.values.yaml",
  ]

  sizing_profiles = [
    for p in local.candidate_profiles : file(p) if fileexists(p)
  ]

  # ----------------------------------------------------------------------------
  # In-cluster TLS
  # ----------------------------------------------------------------------------
  # The chart's own profiles, read from this repository for the same reason the
  # sizing ones are: a profile and the chart version that ships it cannot then
  # disagree. Composed in order — each stage builds on the one before rather
  # than replacing it, which is why this is a prefix of a list and not a lookup.
  #
  # Note these are *chart* surface with no module equivalent, deliberately: which
  # hops are encrypted is a property of the workload, not of the cloud a wrapper
  # is provisioning. The module's job here is to make the staged rollout one
  # input instead of three files a caller has to find.
  mtls_stages = {
    off          = []
    encrypt      = ["mtls"]
    present      = ["mtls", "mtls-phase2"]
    authenticate = ["mtls", "mtls-phase2", "mtls-phase3"]
  }

  mtls_documents = [
    for name in local.mtls_stages[var.internal_tls] :
    file("${local.profile_dir}/${name}.values.yaml")
  ]

  # ----------------------------------------------------------------------------
  # Object storage
  # ----------------------------------------------------------------------------
  storage = var.object_storage

  # Loki names its backend with a lowercase object_store type; Thanos uses its
  # own uppercase dialect and a different config shape per cloud.
  loki_object_store = local.storage == null ? null : lookup({
    aws   = "s3"
    gcp   = "gcs"
    azure = "azure"
  }, local.storage.cloud, null)

  # Loki names its backend in four places and the chart's defaults name `s3` in
  # all of them. Three matter: `storage.object_store.type`, the schema period,
  # and the compactor's delete-request store. Missing one of those does not
  # degrade — it crash-loops the component that reads it, because the client is
  # chosen by name and then validated against a config that was never populated
  # ("no s3 endpoint in config file"). The fourth, `storage.type`, is inert here.
  #
  # The schema period bites hardest: it selects the *chunk* client, so every
  # ingester fails at startup. Its list is append-only across backend
  # migrations, so it is read from the chart rather than restated here — only the
  # backend name is rewritten, and a period added to the chart is carried along
  # for free.
  chart_values = yamldecode(file("${local.chart_dir}/values.yaml"))

  loki_schema_configs = [
    for c in local.chart_values.loki.loki.schemaConfig.configs : merge(c, {
      object_store = local.loki_object_store
      # An unquoted YAML date decodes to an RFC 3339 timestamp, which Loki
      # rejects. Round it back if that is what happened.
      from = try(formatdate("YYYY-MM-DD", c.from), c.from)
    })
  ]

  # Loki and Thanos both reach S3 through the same Thanos objstore client, and
  # that client validates the endpoint itself — an empty one is rejected up
  # front ("no s3 endpoint in config file") rather than falling through to the
  # AWS SDK's regional default. So it is required on the AWS path, for both, and
  # is derived here when the caller named only a region. The global host is the
  # last resort: it works in any region, since the client resolves the bucket's
  # own region from it.
  s3_endpoint_given = local.storage == null || local.storage.cloud != "aws" ? null : coalesce(
    local.storage.endpoint,
    local.storage.region == null ? null : "s3.${local.storage.region}.amazonaws.com",
    "s3.amazonaws.com",
  )

  # An S3-compatible store is normally named by URL, and the objstore client
  # wants a bare `host:port` — given a scheme it fails at startup with
  # "Endpoint url cannot have fully qualified paths", which names neither the
  # offending value nor the component. So the scheme is stripped here rather than
  # made the caller's problem.
  #
  # It also *selects the transport*: `http://` means plain HTTP, which the client
  # will not do unless told. Deriving it from the scheme keeps one fact in one
  # place; as two inputs they could disagree, and the failure for that is a TLS
  # handshake error against a plaintext port.
  s3_endpoint = local.s3_endpoint_given == null ? null : replace(local.s3_endpoint_given, "/^https?:///", "")
  s3_insecure = local.s3_endpoint_given != null && can(regex("^http://", local.s3_endpoint_given))

  # The port object storage is actually on, for Loki's egress NetworkPolicy.
  #
  # Hardcoding 443 here is what broke tier 2: a self-hosted store answers on its
  # own port (rustfs on 9000), the policy blocked the dial, and Loki's index
  # gateway failed with a bare `i/o timeout` — which surfaces to a user as every
  # query hanging until the frontend returns 504, with nothing naming the policy.
  # Thanos hid it further by working fine, since the chart writes no policy for it.
  s3_port = local.s3_endpoint == null ? 443 : try(
    tonumber(regex(":(\\d+)$", local.s3_endpoint)[0]),
    local.s3_insecure ? 80 : 443,
  )

  # 443 stays in the list unconditionally, because this same rule is what grants
  # egress to **STS** for workload identity — always 443, and unrelated to
  # wherever the bucket lives. Swapping it for the store's port rather than
  # adding to it would break IRSA on any deployment that puts S3 somewhere else,
  # and the failure is a credential fetch hanging at pod start, not a config
  # error. A superset also means this can only widen what the rule allowed
  # before, so no existing deployment loses access.
  s3_egress_ports = distinct(concat([local.s3_port], [443]))

  # Static credentials, when the deployment has no workload identity to bind to.
  # Both backends reach S3 through the same Thanos objstore client, but they name
  # the keys differently — `access_key`/`secret_key` in the objstore config,
  # `access_key_id`/`secret_access_key` in Loki's own s3 block — so the pair is
  # rendered twice rather than shared.
  static_s3_credentials = var.object_storage_access_key_id != null

  thanos_objstore_config = local.storage == null ? null : (
    local.storage.cloud == "aws" ? yamlencode({
      type = "S3"
      config = merge(
        {
          bucket   = local.storage.thanos_bucket
          endpoint = local.s3_endpoint
        },
        local.storage.region == null ? {} : { region = local.storage.region },
        # The chart renders this whole document into a Secret
        # (`global.objstore.createSecret`), so the key is not exposed by putting
        # it here.
        !local.static_s3_credentials ? {} : {
          access_key = var.object_storage_access_key_id
          secret_key = var.object_storage_secret_access_key
        },
        !local.s3_insecure ? {} : { insecure = true },
      )
      }) : local.storage.cloud == "gcp" ? yamlencode({
      type   = "GCS"
      config = { bucket = local.storage.thanos_bucket }
      }) : yamlencode({
      type = "AZURE"
      # `storage_account` is as required as `container` — the account is not
      # derivable from the container name, and omitting it fails at startup.
      config = {
        storage_account = local.storage.azure_storage_account
        container       = local.storage.thanos_bucket
      }
    })
  )

  # Emitted as its own document rather than merged into `wiring_values`: a
  # conditional map would force both ternary branches to share a type, and a
  # separate document is closer to how the values list actually composes.
  storage_documents = local.storage == null ? [] : [yamlencode({
    loki = {
      loki = merge({
        storage = {
          bucketNames = {
            chunks = local.storage.loki_bucket
            ruler  = local.storage.loki_bucket
          }
          # Only GCS carries everything it needs in the bucket name. S3 needs an
          # endpoint — Loki does not default one, and every component that
          # touches storage crash-loops without it — and Azure needs the account,
          # which is not derivable from the container name.
          object_store = merge(
            { type = local.loki_object_store },
            local.storage.cloud != "aws" ? {} : {
              s3 = merge(
                { endpoint = local.s3_endpoint },
                # Named rather than left to be parsed back out of the endpoint
                # host, so request signing does not depend on that inference.
                local.storage.region == null ? {} : { region = local.storage.region },
                !local.static_s3_credentials ? {} : {
                  access_key_id     = var.object_storage_access_key_id
                  secret_access_key = var.object_storage_secret_access_key
                },
                !local.s3_insecure ? {} : { insecure = true },
              )
            },
            local.storage.cloud != "azure" ? {} : {
              azure = { account_name = local.storage.azure_storage_account }
            },
          )
          # The legacy selector. Loki ignores it while `use_thanos_objstore` is
          # on, but the chart still renders a `ruler.storage` block from it, so
          # leaving it at the default puts a contradictory s3 store in the config
          # and makes Loki log that it is ignoring it on every start.
          type = local.loki_object_store
        }
        # Selects the chunk client. Left at the chart's default, every ingester
        # crash-loops on a non-AWS backend.
        schemaConfig = { configs = local.loki_schema_configs }
        # Must match storage.object_store.type or the compactor fails at startup.
        compactor = { delete_request_store = local.loki_object_store }
        },
        !local.static_s3_credentials ? {} : {
          # **Load-bearing.** The Loki chart defaults `configStorageType` to
          # ConfigMap, and the rendered config carries `secret_access_key`
          # verbatim — so leaving the default publishes the key to anyone who can
          # read ConfigMaps in the namespace. Thanos needs no equivalent: its
          # objstore document already renders into a Secret.
          configStorageType = "Secret"
        }
      )
      serviceAccount = { annotations = local.storage.loki_service_account_annotations }

      # With NetworkPolicy on, Loki has no egress to object storage or STS
      # unless it is granted. Broad by necessity: the endpoints are outside the
      # cluster and their addresses are not known here. Narrow it to a VPC
      # endpoint's CIDR through additional_values where you can.
      networkPolicy = local.storage.cloud != "aws" ? {} : {
        externalStorage = {
          ports = local.s3_egress_ports
          cidrs = ["0.0.0.0/0"]
        }
      }
    }

    thanos = {
      global = {
        objstore = {
          createSecret = true
          config       = local.thanos_objstore_config
        }
        serviceAccount = { annotations = local.storage.thanos_service_account_annotations }
      }
    }

    alloy-gateway = {
      serviceAccount = { annotations = local.storage.gateway_service_account_annotations }
    }
  })]

  # ----------------------------------------------------------------------------
  # Grafana state database
  # ----------------------------------------------------------------------------
  # Empty unless `grafana_database_host` is set, so the default install keeps the
  # chart's SQLite behavior rather than emitting a half-written `[database]`
  # block. `host` carries the port because Grafana does not default one and a
  # bare host fails to connect.
  # Gated on the resolved locals rather than on the values themselves, so a
  # wrapper computing host and password inside the same apply still gets a plan.
  # See `grafana_database_enabled` in variables.tf.
  #
  # Its own document rather than a map merged into `wiring_values`, for the same
  # reason as `storage_documents`: a ternary has to unify the types of both
  # branches, and `{}` against this object cannot be unified — `terraform plan`
  # fails with "Inconsistent conditional result types". A conditionally empty
  # *list* of documents has no such constraint. The keys here do not collide with
  # the `grafana` block in `wiring_values`, so the two documents compose.
  grafana_database_documents = !local.grafana_database_enabled ? [] : [yamlencode({
    grafana = {
      "grafana.ini" = {
        database = merge(
          {
            type     = "postgres"
            host     = "${var.grafana_database_host}:${var.grafana_database_port}"
            name     = var.grafana_database_name
            user     = var.grafana_database_user
            ssl_mode = var.grafana_database_ssl_mode
          },
          # `$__file{}` rather than the literal: `grafana.ini` renders into a
          # ConfigMap. Omitted entirely when there is no Secret, which is the
          # Cloud SQL Auth Proxy / peer-authentication shape. Both branches are
          # maps of string, so this ternary does unify.
          local.grafana_database_password_secret ? {
            password = "$__file{/etc/secrets/grafana-db/password}"
          } : {},
        )
      }

      # Always emitted, empty when there is no Secret to mount. An empty list is
      # the subchart's own default, so it contributes nothing — and it keeps the
      # conditional inside a list, where the types unify.
      extraSecretMounts = local.grafana_database_secret_mounts
    }
  })]

  # A local because `grafana_https_documents` restates it: Helm replaces lists
  # rather than merging them, so the later document has to carry every mount.
  grafana_database_secret_mounts = local.grafana_database_password_secret ? [{
    name       = "grafana-db"
    secretName = one(kubernetes_secret.grafana_database[*].metadata[0].name)
    mountPath  = "/etc/secrets/grafana-db"
    readOnly   = true
  }] : []

  # ----------------------------------------------------------------------------
  # Grafana serving HTTPS
  # ----------------------------------------------------------------------------
  # A browser-facing certificate exists for Grafana behind an L4 load balancer,
  # which passes TCP through, so the only thing that can present it is Grafana.
  # Having one therefore turns HTTPS on, with the same settings as the chart's
  # `grafana-https` profile, which the chart's render check holds together.
  #
  # The certificate is issued from `var.issuer_ref`, which is what
  # `certificates.external` in `wiring_values` is gated on, unless
  # `var.grafana_external_tls_secret_name` names a Secret that already holds
  # one.
  grafana_external_issued = var.certificates_enabled && var.issuer_ref != null && length(var.grafana_external_dns_names) > 0 && var.grafana_external_tls_secret_name == null
  grafana_https           = local.grafana_external_issued || (var.grafana_external_tls_secret_name != null && length(var.grafana_external_dns_names) > 0)

  # The chart names the Secret it issues `<fullname>-grafana-external-tls`.
  grafana_external_secret = coalesce(var.grafana_external_tls_secret_name, "${local.monitoring_fullname}-grafana-external-tls")

  # After `grafana_database_documents`, whose `extraSecretMounts` it restates.
  # `root_url` is the first external name. A caller's `additional_values` come
  # later, so a different `root_url` there still wins.
  grafana_https_documents = !local.grafana_https ? [] : [yamlencode({
    grafana = {
      service = { port = 443 }
      "grafana.ini" = {
        server = {
          protocol             = "https"
          cert_file            = "/etc/mzmon/grafana-external-tls/tls.crt"
          cert_key             = "/etc/mzmon/grafana-external-tls/tls.key"
          certs_watch_interval = "1h"
          root_url             = "https://${var.grafana_external_dns_names[0]}"
        }
        security = { cookie_secure = true }
      }
      extraSecretMounts = concat(local.grafana_database_secret_mounts, [{
        name       = "grafana-external-tls"
        secretName = local.grafana_external_secret
        mountPath  = "/etc/mzmon/grafana-external-tls"
        readOnly   = true
      }])
      livenessProbe  = { httpGet = { scheme = "HTTPS" } }
      readinessProbe = { httpGet = { scheme = "HTTPS" } }
      # Verified against the public name and the scraper's system roots, which
      # is what a public issuer chains to.
      serviceMonitor = {
        scheme    = "https"
        tlsConfig = { serverName = var.grafana_external_dns_names[0] }
      }
    }
  })]

  # ----------------------------------------------------------------------------
  # Wiring
  # ----------------------------------------------------------------------------
  # `internal_issuer_ref` overrides `issuer_ref` for in-cluster names; with
  # neither set the chart bootstraps its own root. Mirrors materialize-instance,
  # where the same override exists because a public ACME issuer cannot sign
  # cluster-internal names.
  internal_issuer = var.internal_issuer_ref != null ? var.internal_issuer_ref : var.issuer_ref

  wiring_values = {
    materialize-system = {
      namespace = var.materialize_instance_namespace
    }
    materialize-operator = {
      namespace = var.materialize_operator_namespace
    }

    materialize = {
      environmentdSQL = {
        serviceMonitor = { enabled = var.enable_sql_scraper }
        secret = {
          create   = var.enable_sql_scraper
          password = var.enable_sql_scraper ? var.sql_scraper_password : ""
        }
      }
    }

    # The operator module installs metrics-server in the default topology;
    # this only turns ours on when the caller says it does not.
    tags = {
      metrics-server = var.install_metrics_server
    }

    # node-exporter is in the chart's `default` tag, so opting out needs the
    # circuit breaker: tags are OR'd, and `tags.node-exporter = false` would lose
    # to `tags.default = true`.
    node-exporter = {
      enabled = var.install_node_exporter
    }

    grafana = {
      admin = {
        existingSecret = kubernetes_secret.grafana_admin.metadata[0].name
        userKey        = "admin-user"
        passwordKey    = "admin-password"
      }
    }

    # Certificates. The chart takes an issuer per trust domain; this module
    # takes the `materialize-instance` shape (`issuer_ref` plus an optional
    # `internal_issuer_ref` override) and resolves it here, so the two repos are
    # configured the same way even though the charts underneath are not.
    #
    # `group` is not surfaced as a variable — it is always `cert-manager.io` for
    # `Issuer`/`ClusterIssuer`, including issuers backed by an external CA — so it
    # is supplied here rather than becoming a field a caller has to get right.
    # A `for` comprehension rather than a `cond ? {} : {...}` ternary: the two
    # branches of a conditional must unify to one type, and `{}` against an
    # object carrying a nested attribute does not. The comprehension yields a
    # map whose entries simply are or are not present.
    certificates = merge(
      { enabled = var.certificates_enabled },
      { for k, v in {
        internal = local.internal_issuer == null ? {
          # No issuer named: the chart bootstraps a self-signed root scoped to
          # this release. A ClusterIssuer, because split-namespace spreads the
          # components across namespaces a namespaced Issuer cannot sign for.
          selfSigned = { enabled = true }
          } : {
          issuerRef = {
            name  = local.internal_issuer.name
            kind  = local.internal_issuer.kind
            group = local.internal_issuer.group
          }
        }
      } : k => v if var.certificates_enabled },

      # Browser-facing. Only when both an issuer and a name exist — either alone
      # issues nothing, and the chart refuses names without an issuer rather
      # than silently doing nothing. Not when the caller's own Secret holds the
      # certificate: the chart is told its name instead, so the render accepts
      # the mount even when the name is the one the chart would issue to.
      { for k, v in {
        external = {
          issuerRef = {
            name  = try(var.issuer_ref.name, "")
            kind  = try(var.issuer_ref.kind, "")
            group = try(var.issuer_ref.group, "cert-manager.io")
          }
          dnsNames = var.grafana_external_dns_names
        }
      } : k => v if local.grafana_external_issued },
      { for k, v in {
        external = { existingSecret = var.grafana_external_tls_secret_name }
      } : k => v if var.grafana_external_tls_secret_name != null },

      { for k, v in { duration = var.certificate_duration } : k => v if var.certificates_enabled && var.certificate_duration != null },
      { for k, v in { renewBefore = var.certificate_renew_before } : k => v if var.certificates_enabled && var.certificate_renew_before != null },
    )

    # Loki's NetworkPolicy is on by default and the chart requires both
    # namespace selectors when it is — it refuses to render otherwise. They are
    # namespace-derived, so this is wiring only the caller can supply.
    loki = {
      networkPolicy = {
        metrics = {
          namespaceSelector = {
            matchLabels = { "kubernetes.io/metadata.name" = local.namespace }
          }
        }
        ingress = {
          namespaceSelector = {
            matchLabels = { "kubernetes.io/metadata.name" = local.namespace }
          }
        }
      }
    }
  }

  # A document of its own so a null `cluster_name` leaves the chart's default
  # alone rather than writing an empty string over it. `clusterName` is the one
  # source: the chart's `pipeline.env.CLUSTER_NAME` defaults to it for the agent
  # and the gateway (the `cluster` fallback for logs, the metrics
  # `external_labels`), and both rulers read it for alerts. Writing
  # `pipeline.env.CLUSTER_NAME` instead would reach Alloy and not the rulers.
  cluster_name_document = var.cluster_name == null ? [] : [yamlencode({
    clusterName = var.cluster_name
  })]

  # Written for every value, `off` included, so the module's default holds
  # rather than whatever default the chart version carries.
  secret_filter_document = [yamlencode({
    pipeline = {
      logging = {
        secretFilter = {
          mode = var.secret_filter
        }
      }
    }
  })]

  # ----------------------------------------------------------------------------
  # Final ordered list
  # ----------------------------------------------------------------------------
  # Sizing sits before storage so the cloud-specific facts Terraform computes
  # always win over anything a profile happens to set.
  module_documents = concat(
    [yamlencode(local.wiring_values)],
    local.cluster_name_document,
    local.sizing_profiles,
    # After sizing, because the phase-3 profile restates
    # `thanos.receive.extraArgs` and Helm overwrites lists rather than merging
    # them. Either way round one side loses silently — the TLS flags vanish, or
    # `--receive.replication-factor=2` does and Receive falls back to one copy of
    # every series with nothing said. The mTLS profiles restate the replication
    # factor, so they are the safe side to have win.
    local.mtls_documents,
    local.grafana_database_documents,
    local.grafana_https_documents,
    local.storage_documents,
    local.azure_identity_document,
    local.azure_gateway_identity_document,
    local.storage_class_document,
    local.google_cloud_metrics_document,
    local.datadog_metrics_document,
    local.otlp_metrics_document,
    local.prometheus_remote_write_document,
    # After storage_documents, which also writes alloy-gateway.serviceAccount
    # .annotations. Helm deep-merges maps across documents, so both survive; this
    # only decides who wins on a key both set.
    local.gateway_service_account_document,
    local.scheduling_document,
    local.zone_spread_document,
    local.ksm_pod_labels_document,
    # Chart surface a caller sets rather than wiring the module computes; see
    # alerting.tf. Order against the rest does not matter, since nothing above
    # writes `rules` or `alerting`.
    local.alert_rules_document,
    local.alerting_document,
    # Nothing above writes `postgres-exporter`, `tags.postgres-exporter` or
    # `externalDependencies`; see postgres_exporter.tf.
    local.postgres_exporter_document,
    local.consensus_document,
    # Nothing above writes `pipeline.logging.secretFilter`.
    local.secret_filter_document,
    # Pod annotations only, which deep-merge with any other; see trust_bundle.tf.
    local.trust_bundle_document,
    # Nothing above writes an image, a registry or a pull secret; see images.tf.
    local.image_documents,
  )

  # The caller stays last, so `additional_values` still overrides everything —
  # including the pod-template hash, which is derived from it rather than
  # competing with it. See config_hash.tf.
  values = concat(
    local.module_documents,
    [local.config_hash_document],
    var.additional_values,
  )
}

# ==============================================================================
# Dashboards charts
# ==============================================================================
# The dashboards ship as releases of their own, so everything that used to be
# resolved inside one chart is now a value one chart hands another. None of it
# is discoverable at apply time -- a `GrafanaManifest` names its folder by UID
# and its instance by label, and both belong to the main release -- so the module
# derives them here from the same `values.yaml` the main release renders from.
#
# All three dashboards charts take the same values. Each carries one folder's
# dashboards and ignores `folderUids` entries for the other two.
#
# That derivation is the point. Written out as literals, these would be three
# strings that agree with the other chart today and silently stop agreeing the
# first time someone sets `fullnameOverride`.
locals {
  # The main release's resource-name prefix, which is what its folder UIDs are
  # built from. `mzmon` at the chart's default.
  monitoring_fullname = try(local.chart_values.fullnameOverride, "mzmon")

  # Folder name -> UID, mirroring `mzmon.grafana.folderUid`: the key prefixed by
  # the release's fullname, unless that folder adopted an existing UID.
  #
  # Only folders the main chart actually creates are included. A dashboard
  # naming one that is absent has its annotation dropped by its dashboards chart
  # and lands at the root, which is what Grafana would do with it anyway.
  dashboard_folder_uids = {
    for key, folder in try(local.chart_values.dashboards.config.grafana.folders, {}) :
    key => coalesce(
      try(folder.existingUid, "") != "" ? folder.existingUid : null,
      "${local.monitoring_fullname}-${key}",
    )
    if try(folder.create, true)
  }

  # The label the main chart puts on its `Grafana` resource and selects with.
  # Static in `mzmon.grafana.instanceLabels` rather than a value, so it is
  # written out here too; `dashboards_instance_selector` overrides it for an
  # install that narrowed the selector through `connections.grafana.labels`.
  dashboards_instance_selector = coalesce(
    var.dashboards_instance_selector,
    { "monitoring.materialize.cloud/grafana-instance" = "mzmon" },
  )

  dashboards_values = yamlencode(merge(
    {
      grafana = {
        instanceSelector          = { matchLabels = local.dashboards_instance_selector }
        allowCrossNamespaceImport = var.dashboards_allow_cross_namespace_import
        folderUids                = local.dashboard_folder_uids
      }
    },
    var.dashboards_selected == null ? {} : { selected = var.dashboards_selected },
  ))

  # Which dashboards charts to install.
  #
  # `dashboards_selected` is matched against every dashboard, across all three
  # charts, and each chart is handed the whole list; a chart ignores patterns
  # that match nothing it carries. What a chart refuses is a list that matches
  # *none* of its dashboards, so a chart the selection leaves empty is not
  # installed at all. `fileset` uses the same glob syntax as the chart's
  # `Files.Glob` for the stem patterns `selected` takes.
  #
  # A chart whose rendered tree is not readable from here is installed anyway,
  # so that a selection matching nothing in it fails loudly in the chart rather
  # than quietly dropping it.
  dashboards_install = {
    for key, dir in local.dashboards_chart_dirs : key => var.enable_dashboards && (
      var.dashboards_selected == null
      || !fileexists("${dir}/Chart.yaml")
      || length(flatten([
        for pattern in coalesce(var.dashboards_selected, []) :
        tolist(fileset("${dir}/pre-rendered/dashboards/grafana", "${pattern}.yaml"))
      ])) > 0
    )
  }
}
