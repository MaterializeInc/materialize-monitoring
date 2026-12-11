output "namespace" {
  description = "Namespace the monitoring stack is installed into."
  value       = local.namespace
}

output "release_name" {
  description = "Name of the materialize-monitoring Helm release."
  value       = helm_release.monitoring.name
}

output "chart_version" {
  description = "Chart version this release is pinned to."
  value       = helm_release.monitoring.version
}

output "grafana_url" {
  description = "In-cluster URL for Grafana, which is what the module deploys by default. It is HTTPS on port 443 when `grafana_external_dns_names` gives Grafana a certificate, issued or from `grafana_external_tls_secret_name`, and that certificate names the external hostnames rather than this one. The chart can expose Grafana through `grafana.ingress` or `grafana.service` supplied via `additional_values`; this output does not follow that, so use the external hostname you configured there instead."
  value       = "${local.grafana_https ? "https" : "http"}://grafana.${local.namespace}.svc.cluster.local"
}

output "grafana_admin_user" {
  description = "Grafana admin username."
  value       = var.grafana_admin_user
}

output "grafana_admin_password" {
  description = "Grafana admin password."
  value       = local.grafana_admin_password
  sensitive   = true
}

output "grafana_admin_secret_name" {
  description = "Name of the Secret holding the Grafana admin credentials."
  value       = kubernetes_secret.grafana_admin.metadata[0].name
}

output "metrics_url" {
  description = "Thanos Query endpoint. Prometheus-API-compatible, so consumers of a Prometheus URL keep working against it."
  value       = "http://thanos-query.${local.namespace}.svc.cluster.local:9090"
}

output "logs_url" {
  description = "Loki read endpoint (the Loki gateway), which also serves the ruler's rule and alert state. `https` whenever `internal_tls` is not `off`, verified against the internal CA. Reads carry a tenant header; see the chart's datasource configuration."
  # Every stage past `off` composes `mtls.values.yaml`, which moves the gateway's
  # listener to TLS on the same port.
  value = "${var.internal_tls == "off" ? "http" : "https"}://loki-gateway.${local.namespace}.svc.cluster.local:8080"
}

output "remote_write_url" {
  description = "Thanos Receive remote-write endpoint, for writers outside this stack."
  value       = "http://thanos-receive.${local.namespace}.svc.cluster.local:10908/api/v1/receive"
}

# The value a cloud wrapper has to match in a trust policy. Emitted rather than
# left to be derived, so it is copy-pasteable and visibly changes if it changes.
output "workload_identity_subjects" {
  description = "`system:serviceaccount:<namespace>:<sa>` subjects for the components that bind to cloud object storage. Use these when building IRSA / Workload Identity trust policies."
  value = {
    loki          = "system:serviceaccount:${local.namespace}:loki"
    thanos        = "system:serviceaccount:${local.namespace}:thanos-thanos"
    alloy_gateway = "system:serviceaccount:${local.namespace}:alloy-gateway"
  }
}

output "service_account_names" {
  description = "ServiceAccount names the chart renders for storage-bound components."
  value = {
    loki          = "loki"
    thanos        = "thanos-thanos"
    alloy_gateway = "alloy-gateway"
  }
}
