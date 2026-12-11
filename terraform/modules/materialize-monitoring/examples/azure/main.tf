# Azure example: what the per-cloud wrapper module passes in.
#
# Same role as the `aws` and `gcp` examples — a plan-and-render target, not a
# deployable root. Azure is the third shape the module has to express, and it is
# the one that needed new fields: both Loki and Thanos name the storage account
# separately from the container, and neither can derive it.
#
# It also exercises the Workload Identity labelling, which reaches Thanos through
# `global.commonLabels` rather than a `podLabels` the chart does not have, and
# the gateway through `controller.podLabels`. See azure.tf.
# The render check's `workload_identity::pods_labelled` asserts every annotated
# pod is labelled.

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
    cloud = "azure"
    # Containers, not buckets — one storage account holds both, and role
    # assignments scope per container so the two backends stay isolated.
    loki_bucket   = "mzmon-loki"
    thanos_bucket = "mzmon-thanos"

    azure_storage_account = "examplemzmonstg"

    # One identity per backend, each scoped to its own container. The webhook
    # reads the client ID from the annotation; nothing else is needed.
    loki_service_account_annotations = {
      "azure.workload.identity/client-id" = "00000000-0000-0000-0000-000000000001"
    }
    thanos_service_account_annotations = {
      "azure.workload.identity/client-id" = "00000000-0000-0000-0000-000000000002"
    }
    # The gateway's own, for what it reads from Azure Monitor.
    gateway_service_account_annotations = {
      "azure.workload.identity/client-id" = "00000000-0000-0000-0000-000000000003"
    }
  }

  node_selector = { workload = "generic" }

  # Docker Hardened Images through a pull-through cache: the vendor profile and
  # the registry mapping composed, which is the one case where the mapping
  # rewrites a vendor's registry rather than an upstream one.
  hardened_images = {
    vendor       = "docker-hardened-images"
    organization = "example-org"
  }
  image_registries = {
    "docker.io" = "registry.example.com/dockerhub"
  }

  # Grafana's browser-facing certificate from an existing Secret, with no
  # cert-manager in the release at all (`certificates_enabled` stays off). The
  # Secret carries the name the chart would issue to, as it does when a release
  # that used to issue the certificate hands it to another owner. The aws
  # example names a Secret of its own; this one makes the render check cover the
  # name the chart also knows.
  grafana_external_tls_secret_name = "mzmon-grafana-external-tls"
  grafana_external_dns_names       = ["grafana.monitoring.example.com"]
}
