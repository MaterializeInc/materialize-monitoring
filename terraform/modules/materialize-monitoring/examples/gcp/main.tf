# GCP example: what the per-cloud wrapper module passes in.
#
# Same role as the `aws` example beside it — a plan-and-render target, not a
# deployable root. This one carries the weight, because the chart's storage
# defaults are S3-shaped: every backend key the module has to override is
# already correct on AWS and wrong here. A missing one does not degrade, it
# crash-loops the component that reads it, so this is the example that has to
# stay in the render check.
#
# Uses `large` so the other sizing tier gets rendered too (`medium` is the
# chart's own defaults and applies no profile at all).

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
  sizing    = "large"

  materialize_instance_namespace = "materialize-environment"
  materialize_operator_namespace = "materialize"

  # Set so the render check can assert it reaches both Alloy env ConfigMaps.
  cluster_name = "example-gke"

  # Grafana's own state in PostgreSQL rather than SQLite on an emptyDir. Set here
  # so the render check has something to assert against: the observable proof is
  # a `[database]` block in grafana.ini plus the Secret mount the password is read
  # through, neither of which renders if the values miss the paths the subchart
  # actually reads.
  grafana_database_host     = "grafana-db.example.internal"
  grafana_database_password = "example-not-a-real-password"

  # The postgres-exporter, watching the metadata database beside Grafana's, which
  # it adds on its own. Set so the render check can assert the targets reach the
  # scrape, the passwords stay in the Secret, and the declared metadata databases
  # reach the recording rules.
  enable_postgres_exporter = true
  postgres_exporter_targets = [{
    name              = "consensus"
    host              = "10.0.0.3"
    database          = "materialize"
    user              = "materialize"
    metadata_database = true
  }]
  postgres_exporter_passwords = {
    consensus = "example-not-a-real-metadata-password"
  }
  metadata_databases = [{
    flavor      = "cloudsql"
    resource_id = "example-metadata-db"
  }]

  # No `region` or `endpoint`: those are S3-only fields, and Thanos rejects them
  # in a GCS objstore config.
  object_storage = {
    cloud         = "gcp"
    loki_bucket   = "example-mzmon-loki"
    thanos_bucket = "example-mzmon-thanos"

    loki_service_account_annotations = {
      "iam.gke.io/gcp-service-account" = "example-mzmon-loki@example-project.iam.gserviceaccount.com"
    }
    thanos_service_account_annotations = {
      "iam.gke.io/gcp-service-account" = "example-mzmon-thanos@example-project.iam.gserviceaccount.com"
    }
    # The gateway needs this for Google Cloud Monitoring below, not for storage.
    gateway_service_account_annotations = {
      "iam.gke.io/gcp-service-account" = "example-mzmon-gateway@example-project.iam.gserviceaccount.com"
    }
  }

  google_cloud_metrics = {
    min_importance = "recommended"
  }

  node_selector = { workload = "generic" }

  # An ownership label for cost-center allocation. The render check requires it
  # inside the `pods` entry beside the chart's Materialize labels, with the
  # `nodes` entry intact: the module extends the chart's list rather than
  # replacing it.
  kube_state_metrics_pod_labels = ["example.com/cost-center"]

  # A sentinel, not a realistic class name: the render check requires every
  # volumeClaimTemplate to carry it, which is what proves storage_class.tf's
  # fan-out is complete. GCP carries it because C4/N4 take only Hyperdisk, so the
  # default class does not work there at all.
  storage_class = "render-check-storage-class"

  # The other certificate shape: an issuer the operator already runs, plus a
  # browser-facing name. The aws example covers the self-signed default; this one
  # covers bring-your-own, so the render check sees both branches.
  #
  # `internal_issuer_ref` is separate because a public ACME issuer cannot sign
  # in-cluster names — the same reason `materialize-instance` splits them, and
  # why the two variables cannot collapse into one.
  certificates_enabled = true

  issuer_ref = {
    name = "letsencrypt-production"
    kind = "ClusterIssuer"
  }

  internal_issuer_ref = {
    name = "mzmon-internal-ca"
    kind = "ClusterIssuer"
  }

  # Only needed behind an L4 load balancer, which passes TCP through so TLS
  # terminates at the pod. An L7 balancer holding a cloud-managed certificate
  # needs none of this — see the variable's documentation.
  grafana_external_dns_names = ["grafana.monitoring.example.com"]

  # The secret filter on: every log line is scanned, and each credential found is
  # replaced with `<redacted:RULE_ID>` before it's stored. It's an extra layer
  # of protection, not a reason to log credentials.
  secret_filter = "on"

  # Alerting with the receiver Secret owned elsewhere, by External Secrets
  # Operator say: no `alerting_receiver_secrets`, so the module creates no
  # Secret and leaves `alertmanager-receivers` to its owner. The aws example
  # covers the module-owned shape.
  alerting = {
    preset = "evaluation"
    receivers = {
      chat = {
        class = ["normal"]
        config = { slack_configs = [{
          channel      = "#materialize-alerts"
          api_url_file = "/etc/alertmanager/secrets/alertmanager-receivers/slack-url"
        }] }
      }
    }
  }

  # Two environments, a default rule turned off, and the core infrastructure
  # tier replaced with this cluster's own. `infra-memory-high` reads the core
  # tier, so it is selected to give the replacement a rule to land in.
  alert_rules = {
    environment_namespaces = ["materialize-environment", "materialize-staging"]
    selected               = ["infra-memory-high"]
    disabled               = ["pods-stuck-in-waiting"]
    infra_workloads        = { core = ["coredns", "kube-dns", "netd", "konnectivity-agent"] }
  }

  # Chainguard's builds, pulled with a credential. The render check requires the
  # organization in the place of the profile's placeholder, and the pull secret
  # on every pod, the postgres-exporter's included.
  hardened_images = {
    vendor       = "chainguard"
    organization = "example-org"
  }
  image_pull_secrets = ["example-chainguard-credentials"]
}
