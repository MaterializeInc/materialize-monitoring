# AWS example: what the per-cloud wrapper module passes in.
#
# This is not a deployable root on its own — the buckets and IAM roles it names
# are placeholders that a wrapper in materialize-terraform-self-managed would
# create. It exists so the module has a plan target: `make terraform-render`
# plans it, extracts the composed values, and renders the chart against them,
# which catches every value-path typo without needing a cluster.
#
# There is a `gcp` example beside this one, and both are rendered. That is not
# redundancy: the chart's defaults are S3-shaped, so an AWS-only example agrees
# with every default it fails to set, and cannot catch a missing backend key.
#
# Note the relative `source`. An absolute path would make Terraform copy the
# module into .terraform/modules/ without the chart directory beside it, and the
# sizing profiles would not resolve.

terraform {
  required_version = ">= 1.3.0"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.5.0, < 2.18.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.10.0, < 2.39.0"
    }
  }
}

provider "kubernetes" {
  config_path = var.kubeconfig_path
}

provider "helm" {
  kubernetes {
    config_path = var.kubeconfig_path
  }
}

module "monitoring" {
  source = "../../"

  namespace = "monitoring"
  sizing    = "small"

  materialize_instance_namespace = "materialize-environment"
  materialize_operator_namespace = "materialize"

  object_storage = {
    cloud         = "aws"
    loki_bucket   = "example-mzmon-loki"
    thanos_bucket = "example-mzmon-thanos"
    region        = "us-east-1"
    # The regional host, not the global `s3.amazonaws.com`. Both work, but the
    # global one is also the chart's default for Loki — naming it here would
    # make the rendered config look correct whether or not the module actually
    # wrote an endpoint, which is the failure this example is here to catch.
    # Omitting it entirely is supported too: the module derives this same host
    # from `region`.
    endpoint = "s3.us-east-1.amazonaws.com"

    loki_service_account_annotations = {
      "eks.amazonaws.com/role-arn" = "arn:aws:iam::012345678901:role/ExampleLoki"
    }
    thanos_service_account_annotations = {
      "eks.amazonaws.com/role-arn" = "arn:aws:iam::012345678901:role/ExampleThanos"
    }
  }

  # Both SaaS metric destinations, set here so the render check has something to
  # assert against. Each fans out *in addition to* Thanos, and each proves a
  # different half of the credential wiring: Datadog's key reaches an env var the
  # chart names itself, while the OTLP header's variable name is derived by the
  # module and has to match on both sides — the values say `valueEnv`, the Secret
  # supplies it, and a mismatch is silent.
  #
  # The keys are placeholders. They are never sent anywhere: the example is only
  # ever planned, never applied.
  datadog_metrics = {
    site           = "datadoghq.com"
    min_importance = "essential"
  }
  datadog_api_key = "example-not-a-real-datadog-key"

  otlp_metrics = {
    url            = "api.honeycomb.io"
    protocol       = "grpc"
    min_importance = "recommended"

    # Non-secret, so it renders inline rather than through the Secret.
    auth_headers = {
      "x-honeycomb-dataset" = "mzmon"
    }
  }

  otlp_auth_header_secrets = {
    "x-honeycomb-team" = "example-not-a-real-honeycomb-key"
  }

  # Amazon Managed Prometheus alongside the bundled Thanos — the two-destination
  # case the destination map exists for. Each is its own remote-write component,
  # so the tiers really are independent: Thanos keeps everything, AMP takes only
  # the alerting metrics, and AMP's write-ahead log holds only what it will send.
  #
  # `thanos` is restated here to prove the retune path works — the key merges
  # over the chart's built-in destination rather than adding a second one, so a
  # regression that made it add one instead would show up as two Thanos writers.
  #
  # No credentials: SigV4 signs with the IRSA identity bound below. That is the
  # third credential shape in this example, and the only one with nothing in the
  # Secret at all.
  prometheus_remote_write = {
    thanos = {
      min_importance = "all"
    }
    amp = {
      url            = "https://aps-workspaces.us-east-1.amazonaws.com/workspaces/ws-00000000-1111-2222-3333-444444444444/api/v1/remote_write"
      min_importance = "essential"
      auth_type      = "sigv4"
      sigv4_region   = "us-east-1"
    }
  }

  gateway_service_account_annotations = {
    "eks.amazonaws.com/role-arn" = "arn:aws:iam::012345678901:role/ExampleAmpWriter"
  }

  # Certificates, on the recommended shape: no issuer named, so the chart
  # bootstraps a self-signed root scoped to this release rather than reusing the
  # cluster's general-purpose one. Requires cert-manager to already be installed.
  #
  # Issuance and use are separate inputs: this one creates the material, and
  # `internal_tls` below decides how far the hops move off plaintext.
  certificates_enabled = true

  # All the way to client-certificate authentication, which is safe here because
  # this is an example of a *fresh* install. Stepping through `present` first is
  # what a running stack needs — Kubernetes does not order a server's rollout
  # against its clients', so a one-shot cutover stops ingestion on any hop where
  # the server pod happens to roll first.
  internal_tls = "authenticate"

  # Grafana's browser-facing certificate from a Secret something else delivers,
  # a wildcard for the whole domain say, rather than one this release issues.
  # The gcp example covers issuing it; this one covers bring-your-own, so the
  # render check sees both branches.
  grafana_external_tls_secret_name = "example-wildcard-tls"
  grafana_external_dns_names       = ["grafana.monitoring.example.com"]

  # The secret filter in shadow mode: every log line is scanned, and only the
  # lines it would have redacted are stored, already redacted, under
  # `secretfilter="shadow"`. Run it before `on` to see what the rules would
  # replace in your own logs.
  secret_filter = "shadow"

  # Alerting, on the shape a production deployment starts from: a pager for the
  # platform, a chat channel for everything else, and workload alerts routed to
  # the people who own the clusters. Each credential is a key of
  # `alerting_receiver_secrets`, read by path, so none of them reaches the Helm
  # release; the render check asserts both halves.
  alerting = {
    preset = "critical-infrastructure"
    receivers = {
      oncall = {
        class  = ["page"]
        config = { pagerduty_configs = [{ routing_key_file = "/etc/alertmanager/secrets/alertmanager-receivers/pagerduty-key" }] }
      }
      platform = {
        class = ["high", "normal", "low"]
        config = { slack_configs = [{
          channel       = "#platform-alerts"
          api_url_file  = "/etc/alertmanager/secrets/alertmanager-receivers/slack-url"
          send_resolved = true
        }] }
      }
      data-team = {
        config = { slack_configs = [{
          channel      = "#data-platform"
          api_url_file = "/etc/alertmanager/secrets/alertmanager-receivers/data-team-slack-url"
        }] }
      }
    }
    routes = {
      extra = [{ matchers = ["audience=\"workload\""], receiver = "data-team", continue = true }]
    }
  }

  # Placeholders, never sent anywhere: the example is only ever planned.
  alerting_receiver_secrets = {
    "pagerduty-key"       = "example-not-a-real-pagerduty-key"
    "slack-url"           = "https://hooks.slack.com/services/example-not-a-real-webhook"
    "data-team-slack-url" = "https://hooks.slack.com/services/example-not-a-real-webhook-2"
  }

  # A workload whose clusters take hours to hydrate, and a rule outside the
  # default set turned on.
  alert_rules = {
    selected = ["cluster-cpu-high"]
    overrides = {
      cluster-hydration-stuck = { for_duration = "6h" }
      cluster-cpu-high        = { labels = { severity = "notice" } }
    }
    excluded_namespaces = ["materialize-scratch"]
  }

  node_selector = { workload = "generic" }

  tolerations = [
    {
      key      = "dedicated"
      operator = "Equal"
      value    = "monitoring"
      effect   = "NoSchedule"
    },
  ]

  # A private mirror with one project per upstream registry, and the credential
  # to pull from it. Set so the render check can assert that no image stays on a
  # mapped registry and that every pod carries the pull secret.
  image_registries = {
    "docker.io"       = "registry.example.com/dockerhub"
    "quay.io"         = "registry.example.com/quay"
    "ghcr.io"         = "registry.example.com/ghcr"
    "registry.k8s.io" = "registry.example.com/registry-k8s-io"
  }
  image_pull_secrets = ["example-registry-credentials"]
}
