{{- /* Grafana helpers. */}}

{{- /*
Check if the bundled Grafana server is enabled.

This returns a truthy string if enabled and a falsy string (empty) if not.

Usage:
  {{- if ( include "mzmon.grafana.enabled" $ ) }}
    ...
  {{- end }}
*/}}
{{- define "mzmon.grafana.enabled" }}
  {{- $values := $.Values.grafana | required "grafana is missing from values." }}
  {{- $tags := $.Values.tags }}
  {{- if hasKey $values "enabled" }}
    {{- ternary "true" "" $values.enabled }}
  {{- else }}
    {{- if ( or $tags.default ( index $tags "managed-grafana" ) ( index $tags "grafana-standalone" ) ) }}
      {{- "true" }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
Check if grafana-operator is enabled.

This returns a truthy string if enabled and a falsy string (empty) if not.

Usage:
  {{- if ( include "mzmon.grafanaOperator.enabled" $ ) }}
    ...
  {{- end }}
*/}}
{{- define "mzmon.grafanaOperator.enabled" }}
  {{- $values := index $.Values "grafana-operator" | required "grafana-operator is missing from values." }}
  {{- $tags := $.Values.tags }}
  {{- if hasKey $values "enabled" }}
    {{- ternary "true" "" $values.enabled }}
  {{- else }}
    {{- if ( or $tags.default ( index $tags "managed-grafana" ) ( index $tags "grafana-operator" ) ) }}
      {{- "true" }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
Annotation that orders a resource after the bundled grafana-operator.

Pulumi and other tools that apply the rendered manifests themselves run no Helm
hooks, so the `pre-delete` cleanup never happens under them. They do read
`config.kubernetes.io/depends-on`, and delete the resource, waiting out its
finalizer, before they delete the operator. Helm ignores the annotation.

Renders nothing when the operator is not part of this release.

Usage:
  annotations:
    {{- include "mzmon.grafanaOperator.dependsOn" $ | nindent 4 }}
*/}}
{{- define "mzmon.grafanaOperator.dependsOn" -}}
  {{- with index $.Subcharts "grafana-operator" -}}
config.kubernetes.io/depends-on: {{ printf "apps/namespaces/%s/Deployment/%s" ( include "grafana-operator.namespace" . ) ( include "grafana-operator.fullname" . ) | quote }}
  {{- end }}
{{- end }}

{{- /*
Get the grafana-operator namespace.

Usage:
  {{ include "mzmon.grafanaOperator.namespace" $ }}
*/}}
{{- define "mzmon.grafanaOperator.namespace" }}
  {{- $values := index $.Values "grafana-operator" | default dict }}
  {{- $ns := $values.namespaceOverride | default ( include "mzmon.namespace" $ ) }}
  {{- printf "%s" $ns }}
{{- end }}

{{- /*
Namespace the bundled Grafana runs in.

Mirrors the `grafana` subchart's own `grafana.namespace` helper, so the URL we
hand grafana-operator always points at the namespace the Service actually
lands in. The `split-namespace` profile moves Grafana out of the release
namespace, which is exactly the case a hardcoded `.Release.Namespace` breaks.

Usage:
  {{ include "mzmon.grafana.namespace" $ }}
*/}}
{{- define "mzmon.grafana.namespace" }}
  {{- $ns := $.Values.grafana.namespaceOverride | default ( include "mzmon.namespace" $ ) }}
  {{- printf "%s" $ns }}
{{- end }}

{{- /*
Resource name prefix for the bundled Grafana.

Mirrors the `grafana` subchart's `grafana.fullname` helper. `values.yaml` pins
`grafana.fullnameOverride` to `grafana` for a deterministic name, but the
release-name derivation is reproduced here so that clearing the override still
resolves to whatever the subchart actually names its Service — the parent
chart's own `mzmon.fullname` is *not* the same string.

Usage:
  {{ include "mzmon.grafana.fullname" $ }}
*/}}
{{- define "mzmon.grafana.fullname" }}
  {{- $values := $.Values.grafana | required "grafana is missing from values." }}
  {{- if $values.fullnameOverride }}
    {{- $values.fullnameOverride | trunc 63 | trimSuffix "-" }}
  {{- else }}
    {{- $name := $values.nameOverride | default "grafana" }}
    {{- if contains $name $.Release.Name }}
      {{- $.Release.Name | trunc 63 | trimSuffix "-" }}
    {{- else }}
      {{- printf "%s-%s" $.Release.Name $name | trunc 63 | trimSuffix "-" }}
    {{- end }}
  {{- end }}
{{- end }}

{{- /*
Port the bundled Grafana Service listens on.

The `grafana` subchart defaults `service.port` to 80 and routes it to the
container's 3000, so the pod port is the wrong number to dial. Read the value
rather than hardcoding either one.

Usage:
  {{ include "mzmon.grafana.servicePort" $ }}
*/}}
{{- define "mzmon.grafana.servicePort" }}
  {{- dig "service" "port" 80 ( $.Values.grafana | default dict ) }}
{{- end }}

{{- /*
Scheme the bundled Grafana serves on: `https` or `http`.

`grafana.ini.server.protocol` decides it. `https` and `h2` both terminate TLS
in Grafana itself; anything else is plaintext. The socket protocols serve no
TCP port at all, so they read as `http` and leave the in-cluster URL as wrong
as it would be anyway.

Usage:
  {{ include "mzmon.grafana.scheme" $ }}
*/}}
{{- define "mzmon.grafana.scheme" }}
  {{- $server := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "server" ) | fromYaml }}
  {{- if has ( $server.protocol | default "http" | toString ) ( list "https" "h2" ) }}
    {{- "https" }}
  {{- else }}
    {{- "http" }}
  {{- end }}
{{- end }}

{{- /*
In-cluster base URL for the bundled Grafana.

The scheme follows what Grafana serves, so a Grafana terminating TLS is dialed
over TLS. The host is the Service's in-cluster name, which a public certificate
does not carry; see the `Grafana` resource's `client.tls` for what that means
to grafana-operator.

Usage:
  {{ include "mzmon.grafana.url" $ }}
*/}}
{{- define "mzmon.grafana.url" }}
  {{- printf "%s://%s.%s:%s"
    ( include "mzmon.grafana.scheme" $ )
    ( include "mzmon.grafana.fullname" $ )
    ( include "mzmon.grafana.namespace" $ )
    ( include "mzmon.grafana.servicePort" $ ) }}
{{- end }}

{{- /*
Name of the Secret holding the bundled Grafana's admin credentials.

With no `grafana.admin.existingSecret`, the subchart creates a Secret named
after itself. Otherwise it consumes the named Secret and creates nothing.

Usage:
  {{ include "mzmon.grafana.adminSecret" $ }}
*/}}
{{- define "mzmon.grafana.adminSecret" }}
  {{- $admin := dig "admin" dict ( $.Values.grafana | default dict ) }}
  {{- $admin.existingSecret | default ( include "mzmon.grafana.fullname" $ ) }}
{{- end }}

{{- /*
Keys within `mzmon.grafana.adminSecret` holding the admin user and password.

`grafana.admin.userKey` / `passwordKey` only apply to an `existingSecret` — the
Secret the subchart generates itself always uses the literal `admin-user` and
`admin-password` keys regardless of those settings.

Usage:
  {{ include "mzmon.grafana.adminUserKey" $ }}
  {{ include "mzmon.grafana.adminPasswordKey" $ }}
*/}}
{{- define "mzmon.grafana.adminUserKey" }}
  {{- $admin := dig "admin" dict ( $.Values.grafana | default dict ) }}
  {{- if $admin.existingSecret }}
    {{- $admin.userKey | default "admin-user" }}
  {{- else }}
    {{- "admin-user" }}
  {{- end }}
{{- end }}

{{- define "mzmon.grafana.adminPasswordKey" }}
  {{- $admin := dig "admin" dict ( $.Values.grafana | default dict ) }}
  {{- if $admin.existingSecret }}
    {{- $admin.passwordKey | default "admin-password" }}
  {{- else }}
    {{- "admin-password" }}
  {{- end }}
{{- end }}

{{- /*
Namespace the `Grafana` resource itself lives in.

In `bundled` mode this follows the Grafana it points at, because
grafana-operator resolves the credential references on a `Grafana` resource
within that resource's *own* namespace — a `SecretKeySelector` carries no
namespace and cannot reach across one. Under the `split-namespace` profile that
keeps the resource next to the Secret the `grafana` subchart owns.

Every other mode has no such Secret to sit beside, so the resource stays with
the rest of this chart's resources.

Usage:
  {{ include "mzmon.grafana.instanceNamespace" $ }}
*/}}
{{- define "mzmon.grafana.instanceNamespace" }}
  {{- if ( eq $.Values.connections.grafana.mode "bundled" ) }}
    {{- include "mzmon.grafana.namespace" $ }}
  {{- else }}
    {{- include "mzmon.namespace" $ }}
  {{- end }}
{{- end }}

{{- /*
Whether Grafana resources need to match an instance outside their own namespace.

`allowCrossNamespaceImport` defaults to false in the CRDs, so a dashboard only
ever finds a `Grafana` in its own namespace unless this is set. Honors an
explicit `dashboards.config.grafana.manifest.allowCrossNamespaceImport`, and
otherwise infers it by comparing where the resources land.

Returns a truthy string when required, empty when not.

Usage:
  {{- if ( include "mzmon.grafana.crossNamespace" $ ) }}
*/}}
{{- define "mzmon.grafana.crossNamespace" }}
  {{- $explicit := $.Values.dashboards.config.grafana.manifest.allowCrossNamespaceImport }}
  {{- if not ( kindIs "invalid" $explicit ) }}
    {{- if $explicit }}true{{ end }}
  {{- else if ne ( include "mzmon.grafana.instanceNamespace" $ ) ( include "mzmon.namespace" $ ) }}
    {{- "true" }}
  {{- end }}
{{- end }}

{{- /*
Labels identifying the Grafana instance this chart's Grafana resources target.

These are applied to the `Grafana` resource *and* used as the default
`instanceSelector` for everything the chart pushes into it, so the two sides
cannot drift apart.

The static label matters for more than convenience: grafana-operator treats an
empty `matchLabels` as "match every Grafana instance", not "match none", and it
watches all namespaces by default. Without a non-empty selector the Materialize
dashboards land in every Grafana in the cluster.

`connections.grafana.labels` is merged over the static label. Add to it to
narrow the selector further (e.g. per-release scoping when two
`materialize-monitoring` releases share a cluster); it can also replace the
static value, since both sides are rendered from this same helper.

Usage:
  labels:
    {{- include "mzmon.grafana.instanceLabels" $ | nindent 4 }}
*/}}
{{- define "mzmon.grafana.instanceLabels" }}
  {{- $static := dict "monitoring.materialize.cloud/grafana-instance" "mzmon" }}
  {{- $labels := deepCopy ( $.Values.connections.grafana.labels | default dict ) }}
  {{- merge $labels $static | toYaml }}
{{- end }}

{{- /*
UID of one dashboard folder.

The single place a folder key becomes a UID, so `folders.yaml` (which creates
the folder) and `dashboards.yaml` (which points dashboards at it) cannot
disagree about what it is called.

Derived from the release, because a UID is cluster-wide in Grafana and two
releases must not collide on one. `existingUid` opts out of that and adopts a
folder someone else already owns.

Returns empty for a key with no entry in `folders` — the caller decides whether
that is a dashboard to leave at the root or a folder not to create.

Usage:
  {{ include "mzmon.grafana.folderUid" ( dict "root" $ "key" "materialize" ) }}
*/}}
{{- define "mzmon.grafana.folderUid" }}
  {{- $root := .root }}
  {{- $folder := index $root.Values.dashboards.config.grafana.folders .key | default dict }}
  {{- if $folder.existingUid }}
    {{- $folder.existingUid }}
  {{- else if $folder }}
    {{- printf "%s-%s" ( include "mzmon.fullname" $root ) .key }}
  {{- end }}
{{- end }}

{{- /*
Label selector for the pre-delete cleanup hook, as `k=v,k=v`.

Two scopes, because the safe one depends on what this release owns.

**`instance`** (the default) selects everything pointed at *this* Grafana, by the
same labels the resources carry and their `instanceSelector` matches. That
deliberately reaches beyond this release: the `materialize-monitoring-dashboards*`
charts are releases of their own whose `GrafanaManifest`s carry the operator's
finalizer, and nothing in their own teardown runs when this chart is the one being
removed. Take
grafana-operator away without clearing them and they wedge in `Terminating` with
no remover.

It is still bounded. It cannot touch resources aimed at a Grafana this release
did not create, which is the case `release` exists to protect and the reason
`--all` was never an option.

**`release`** is the narrow form: only what this release created. Correct when
grafana-operator is *not* ours to remove — the operator survives the uninstall
and clears any other release's finalizers itself — and the escape hatch if the
broader sweep ever reaches something it should not.

Usage:
  - --selector={{ include "mzmon.grafana.cleanupSelector" $ }}
*/}}
{{- define "mzmon.grafana.cleanupSelector" }}
  {{- $scope := $.Values.cleanup.grafanaOperator.scope | default "instance" }}
  {{- if and ( eq $scope "instance" ) ( include "mzmon.grafanaOperator.enabled" $ ) }}
    {{- $pairs := list }}
    {{- range $k, $v := ( include "mzmon.grafana.instanceLabels" $ | fromYaml ) }}
      {{- $pairs = append $pairs ( printf "%s=%s" $k $v ) }}
    {{- end }}
    {{- join "," $pairs }}
  {{- else }}
    {{- printf "app.kubernetes.io/instance=%s" $.Release.Name }}
  {{- end }}
{{- end }}

{{- /*
Whether a bundled datasource should be provisioned.

Honors an explicit `connections.datasources.<name>.enabled`, and otherwise
follows whether the backend it points at is deployed, by this release or by
another one that `otherReleases` names. Pointing at a backend this chart does
not run means setting `enabled` explicitly.

Returns a truthy string when it should be, empty when not.

Usage:
  {{- if ( include "mzmon.grafana.datasource.enabled" ( dict "root" $ "name" "thanos" ) ) }}
*/}}
{{- define "mzmon.grafana.datasource.enabled" }}
  {{- $root := .root }}
  {{- $ds := index $root.Values.connections.datasources .name }}
  {{- if not $root.Values.connections.datasources.enabled }}
    {{- /* The whole group is off. */}}
  {{- else if not ( kindIs "invalid" $ds.enabled ) }}
    {{- ternary "true" "" $ds.enabled }}
  {{- else }}
    {{- include "mzmon.deployed" ( dict "root" $root "component" .name ) }}
  {{- end }}
{{- end }}

{{- /*
Tenant the Loki datasource reads as, sent as `X-Scope-OrgID`.

The bundled Loki runs `auth_enabled: true`, so reads carry a tenant or fail.
Defaults to the tenant the pipeline writes to, which is only unambiguous while
`pipeline.logging.tenancy.tenantMap` is uniformly `static` — see
`mzmon.grafana.validate`.

An explicit empty string is honored as "send no header"; `null` means default.

Usage:
  {{ include "mzmon.grafana.loki.tenant" $ }}
*/}}
{{- define "mzmon.grafana.loki.tenant" }}
  {{- $tenant := $.Values.connections.datasources.loki.tenant }}
  {{- if kindIs "invalid" $tenant }}
    {{- $.Values.pipeline.logging.tenancy.staticTenant }}
  {{- else }}
    {{- $tenant }}
  {{- end }}
{{- end }}

{{- /*
The scrape interval the Thanos datasource declares, as `jsonData.timeInterval`.

Grafana takes this as the datasource's scrape interval, and with it computes
`$__rate_interval = max($__interval + timeInterval, 4 × timeInterval)`. Left
unset it assumes 15s, so the window is a minute at any range up to several hours.
A minute over a 60s scrape holds one sample, and `rate()` of one sample is
nothing: the panel draws scattered points, or none.

The value is the slowest scrape the chart's own pipeline runs, the gateway's
kubelet (cAdvisor) and kube-proxy scrapes, so it follows them rather than
repeating them as a literal. A family scraped faster than this gets a coarser
minimum step and still draws; one scraped slower would draw nothing.

Usage:
  {{ include "mzmon.grafana.thanos.timeInterval" $ }}
*/}}
{{- define "mzmon.grafana.thanos.timeInterval" }}
  {{- $metrics := dig "metrics" dict ( $.Values.pipeline | default dict ) }}
  {{- $slowest := "" }}
  {{- $slowestSeconds := -1 }}
  {{- range $interval := list ( dig "kubelet" "scrapeInterval" "" $metrics ) ( dig "kubeProxy" "scrapeInterval" "" $metrics ) }}
    {{- $seconds := include "mzmon.alloyGateway.provider.seconds" $interval }}
    {{- if and $seconds ( gt ( atoi $seconds ) $slowestSeconds ) }}
      {{- $slowest = $interval | toString }}
      {{- $slowestSeconds = atoi $seconds }}
    {{- end }}
  {{- end }}
  {{- $slowest }}
{{- end }}

{{- /*
Grafana's own `grafana.ini` config, as a dict.

The key has a dot in it, so it is not reachable with `dig`'s path form.

Usage:
  {{- $ini := include "mzmon.grafana.ini" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.ini" }}
  {{- index ( $.Values.grafana | default dict ) "grafana.ini" | default dict | toYaml }}
{{- end }}

{{- /*
One section of `grafana.ini`, as a dict, safe when it is absent or explicitly
null.

`dig`'s multi-key form walks the intermediate levels with a type assertion, so
`unified_alerting: null` — which is how a values file *removes* a section a
profile set — errors the render rather than reading as absent. Every section
lookup goes through here instead.

Usage:
  {{- $db := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "database" ) | fromYaml }}
*/}}
{{- define "mzmon.grafana.iniSection" }}
  {{- $ini := include "mzmon.grafana.ini" .root | fromYaml }}
  {{- $section := index $ini .name }}
  {{- if kindIs "map" $section }}
    {{- $section | toYaml }}
  {{- else }}
    {{- dict | toYaml }}
  {{- end }}
{{- end }}

{{- /*
One sub-map of the `grafana` subchart's values, safe when absent or null.

Same hazard as `mzmon.grafana.iniSection`, one level up.

Usage:
  {{- $svc := include "mzmon.grafana.section" ( dict "root" $ "name" "service" ) | fromYaml }}
*/}}
{{- define "mzmon.grafana.section" }}
  {{- $values := .root.Values.grafana | default dict }}
  {{- $section := index $values .name }}
  {{- if kindIs "map" $section }}
    {{- $section | toYaml }}
  {{- else }}
    {{- dict | toYaml }}
  {{- end }}
{{- end }}

{{- /*
Whether Grafana's state lives in a database more than one replica can share.

SQLite — the default, on `emptyDir` or on a PersistentVolume — tolerates exactly
one writer, so it is what pins the bundled Grafana to a single replica.

Returns a truthy string when the backend is shared, empty when not.

Usage:
  {{- if ( include "mzmon.grafana.sharedDatabase" $ ) }}
*/}}
{{- define "mzmon.grafana.sharedDatabase" }}
  {{- $db := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "database" ) | fromYaml }}
  {{- $type := $db.type | default "" }}
  {{- if has $type ( list "postgres" "mysql" ) }}
    {{- "true" }}
  {{- end }}
{{- end }}

{{- /*
The most Grafana replicas this configuration can run at once.

`replicas` is the floor; an enabled HPA raises the ceiling to its `maxReplicas`.
Correctness checks have to read the ceiling, not the floor — an HPA that scales
a SQLite-backed Grafana out is just as wrong as setting `replicas: 3`, and it
happens later, under load, rather than at install.

Usage:
  {{- $max := int ( include "mzmon.grafana.maxReplicas" $ ) }}
*/}}
{{- define "mzmon.grafana.maxReplicas" }}
  {{- $replicas := int ( dig "replicas" 1 ( $.Values.grafana | default dict ) ) }}
  {{- $auto := include "mzmon.grafana.section" ( dict "root" $ "name" "autoscaling" ) | fromYaml }}
  {{- if $auto.enabled }}
    {{- $max := int ( $auto.maxReplicas | default 1 ) }}
    {{- if gt $max $replicas }}
      {{- $replicas = $max }}
    {{- end }}
  {{- end }}
  {{- $replicas }}
{{- end }}

{{- /*
Whether Grafana is reachable from outside the cluster.

An Ingress or any Service type other than `ClusterIP` puts Grafana on a network
this chart cannot characterize, which is the point at which its state, its TLS
posture, and its authentication stop being demo concerns.

Returns a truthy string when exposed, empty when not.

Usage:
  {{- if ( include "mzmon.grafana.exposed" $ ) }}
*/}}
{{- define "mzmon.grafana.exposed" }}
  {{- $service := include "mzmon.grafana.section" ( dict "root" $ "name" "service" ) | fromYaml }}
  {{- $ingress := include "mzmon.grafana.section" ( dict "root" $ "name" "ingress" ) | fromYaml }}
  {{- if or $ingress.enabled ( ne ( $service.type | default "ClusterIP" ) "ClusterIP" ) }}
    {{- "true" }}
  {{- end }}
{{- end }}

{{- /*
Validate the Grafana configuration.

Usage:
  {{- $res := include "mzmon.grafana.validate" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate" }}
  {{- $errors := list }}
  {{- $warnings := list }}

  {{- /*
  These read the `grafana` subchart's values, so they only mean anything when
  this release actually deploys it. An `external` or `operator` instance is
  configured somewhere this chart cannot see.
  */}}
  {{- if ( include "mzmon.grafana.enabled" $ ) }}
    {{- range $name := list "persistence" "exposure" "https" "disruption" "security" "networkPolicy" }}
      {{- $res := include ( printf "mzmon.grafana.validate.%s" $name ) $ | fromYaml }}
      {{- $errors = concat $errors $res.errors | default list }}
      {{- $warnings = concat $warnings $res.warnings | default list }}
    {{- end }}
  {{- end }}

  {{- range $name := list "datasources" "instance" }}
    {{- $res := include ( printf "mzmon.grafana.validate.%s" $name ) $ | fromYaml }}
    {{- $errors = concat $errors $res.errors | default list }}
    {{- $warnings = concat $warnings $res.warnings | default list }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate that nothing selects a `Grafana` resource the chart was told not to
create.

The folders and datasources select the chart's own instance by its labels unless
`dashboards.config.grafana.manifest.instanceSelector` names another. With
`connections.grafana.enabled: false` that instance does not exist, and
grafana-operator reports `the instanceSelector can't find matching grafana` on
each of them rather than failing anything.

Usage:
  {{- $res := include "mzmon.grafana.validate.instance" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.instance" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $dashboards := $.Values.dashboards.config.grafana }}

  {{- if and ( not $.Values.connections.grafana.enabled ) ( not $dashboards.manifest.instanceSelector ) }}
    {{- $selecting := list }}
    {{- /* Mirrors the gate in grafana-folders.yaml. */}}
    {{- if and $dashboards.enabled ( eq $dashboards.mode "operator" ) }}
      {{- range $key, $folder := $dashboards.folders }}
        {{- if and ( kindIs "map" $folder ) ( dig "create" true $folder ) }}
          {{- $selecting = append $selecting ( printf "dashboards.config.grafana.folders.%s" $key ) }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- range $name := list "thanos" "loki" "alertmanager" }}
      {{- if ( include "mzmon.grafana.datasource.enabled" ( dict "root" $ "name" $name ) ) }}
        {{- $selecting = append $selecting ( printf "connections.datasources.%s" $name ) }}
      {{- end }}
    {{- end }}
    {{- if $selecting }}
      {{- $errors = append $errors ( printf "connections.grafana.enabled is false, so this chart creates no Grafana resource, but these still select it: %s. Turn them off, or point them at a Grafana resource you manage with dashboards.config.grafana.manifest.instanceSelector." ( join ", " $selecting ) ) }}
    {{- end }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate that Grafana's own state survives the pod it runs in.

Grafana keeps users, service accounts and tokens, annotations, dashboard
versions and permissions, preferences, and alert-rule state in a database of its
own — separate from the observability data in Thanos and Loki, which is never at
risk here. The dashboards this chart installs are re-pushed by grafana-operator
every `resyncPeriod`, so they come back on their own. Everything a human created
through the UI does not.

Usage:
  {{- $res := include "mzmon.grafana.validate.persistence" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.persistence" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $values := $.Values.grafana | default dict }}
  {{- $db := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "database" ) | fromYaml }}
  {{- $shared := include "mzmon.grafana.sharedDatabase" $ }}
  {{- $replicas := int ( include "mzmon.grafana.maxReplicas" $ ) }}
  {{- $persistence := include "mzmon.grafana.section" ( dict "root" $ "name" "persistence" ) | fromYaml }}
  {{- $modes := $persistence.accessModes | default ( list "ReadWriteOnce" ) }}
  {{- $rwo := not ( or ( has "ReadWriteMany" $modes ) ( has "ReadWriteOncePod" $modes ) ) }}

  {{- if and ( gt $replicas 1 ) ( not $shared ) }}
    {{- $errors = append $errors ( printf "Grafana can run up to %d replicas but grafana.ini.database is not set, so each one carries its own SQLite file. Users, service accounts, annotations, and preferences would differ depending on which pod answered the request. Point grafana.ini.database at PostgreSQL (see the grafana-postgres profile), or run a single replica." $replicas ) }}
  {{- end }}

  {{- if $persistence.enabled }}
    {{- if and ( gt $replicas 1 ) $rwo }}
      {{- $errors = append $errors ( printf "grafana.persistence is enabled with %s access but Grafana can run up to %d replicas. Only one pod can attach the volume, so the rest stay Pending. Use ReadWriteMany, or drop the volume and use PostgreSQL." ( join "/" $modes ) $replicas ) }}
    {{- end }}
    {{- $strategy := ( include "mzmon.grafana.section" ( dict "root" $ "name" "deploymentStrategy" ) | fromYaml ).type | default "RollingUpdate" }}
    {{- $sts := or ( dig "useStatefulSet" false $values ) ( has ( $persistence.type | default "pvc" ) ( list "sts" "StatefulSet" "statefulset" ) ) }}
    {{- if and $rwo ( not $sts ) ( ne $strategy "Recreate" ) }}
      {{- $errors = append $errors ( printf "grafana.persistence is enabled on a %s volume but grafana.deploymentStrategy.type is %q. A rolling update deadlocks: the replacement pod waits for a volume the outgoing pod has not released, and the outgoing pod is not terminated until the replacement is Ready. Set grafana.deploymentStrategy.type=Recreate, which accepts a short outage on every upgrade in exchange for upgrades that finish." ( join "/" $modes ) $strategy ) }}
    {{- end }}
  {{- else if not $shared }}
    {{- /*
    Losing UI state every restart is tolerable while Grafana is a bundled extra
    reached through `port-forward`. It stops being tolerable the moment Grafana
    is the primary interface to the stack, so warn at exactly that point rather
    than on every demo install.
    */}}
    {{- if ( include "mzmon.grafana.exposed" $ ) }}
      {{- $warnings = append $warnings "Grafana is reachable from outside the cluster but stores its state in SQLite on an emptyDir, so every user, service-account token, annotation, and preference created through the UI is lost on the next restart, upgrade, or reschedule. Apply the grafana-postgres profile, or grafana-pvc if no database is available." }}
    {{- end }}
  {{- end }}

  {{- if $shared }}
    {{- $host := $db.host | default "" }}
    {{- if not $host }}
      {{- $errors = append $errors ( printf "grafana.ini.database.type is %q but no host is set, so Grafana falls back to localhost and crash-loops on connect. Set grafana.ini.database.host, including the port." ( $db.type | default "" ) ) }}
    {{- else if contains "<" $host }}
      {{- $errors = append $errors ( printf "grafana.ini.database.host is still the profile placeholder (%s). Set it to the real database host, including the port." $host ) }}
    {{- else if not ( contains ":" $host ) }}
      {{- $warnings = append $warnings ( printf "grafana.ini.database.host is %q with no port. Grafana does not default one for a bare host and the connection fails; write it as host:5432." $host ) }}
    {{- end }}
    {{- $sslMode := $db.ssl_mode | default "" }}
    {{- if or ( not $sslMode ) ( eq $sslMode "disable" ) }}
      {{- $warnings = append $warnings ( printf "grafana.ini.database.ssl_mode is %q, so Grafana's credentials and every row it reads cross the network unencrypted. Prefer verify-full with ca_cert_path; require encrypts but does not authenticate the server." ( $sslMode | default "unset" ) ) }}
    {{- end }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate how Grafana is reached.

Follows the load-balancer convention the Terraform modules already enforce:
internal by default, and public only against an explicit allowlist. Where the
chart can see the allowlist it requires one; where it cannot — an Ingress, whose
scope lives in the controller's annotations — it checks the things it can see
instead: TLS, `root_url`, and whether anything but the admin password stands
between the internet and the data.

Usage:
  {{- $res := include "mzmon.grafana.validate.exposure" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.exposure" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $ini := include "mzmon.grafana.ini" $ | fromYaml }}
  {{- $ingress := include "mzmon.grafana.section" ( dict "root" $ "name" "ingress" ) | fromYaml }}
  {{- $service := include "mzmon.grafana.section" ( dict "root" $ "name" "service" ) | fromYaml }}
  {{- $svcType := $service.type | default "ClusterIP" }}
  {{- $acked := $.Values.connections.grafana.allowPublicAccess }}

  {{- if $ingress.enabled }}
    {{- $hosts := $ingress.hosts | default list }}
    {{- if not $hosts }}
      {{- $errors = append $errors "grafana.ingress is enabled but grafana.ingress.hosts is empty, so the Ingress carries no rules and routes nothing. Set the hostname Grafana should answer on." }}
    {{- else if has "chart-example.local" $hosts }}
      {{- $errors = append $errors "grafana.ingress.hosts still contains the upstream placeholder chart-example.local. Set the hostname Grafana should answer on." }}
    {{- end }}
    {{- if not ( $ingress.tls | default list ) }}
      {{- $warnings = append $warnings "grafana.ingress has no tls block. Grafana authenticates with a session cookie, so without TLS that cookie and the admin password cross the network in the clear. Terminate TLS at the Ingress, or at the load balancer in front of it if the certificate lives there." }}
    {{- end }}
  {{- end }}

  {{- if eq $svcType "LoadBalancer" }}
    {{- if not ( $service.loadBalancerSourceRanges | default list ) }}
      {{- $msg := "grafana.service.type is LoadBalancer with no grafana.service.loadBalancerSourceRanges, so Grafana answers every address the load balancer accepts. Set the CIDRs allowed to reach it." }}
      {{- if $acked }}
        {{- $warnings = append $warnings ( printf "%s connections.grafana.allowPublicAccess is set, so this is permitted — confirm the allowlist really is enforced somewhere the chart cannot see it, such as a security group or an authenticating proxy." $msg ) }}
      {{- else }}
        {{- $errors = append $errors ( printf "%s If the allowlist is enforced elsewhere — a security group, an egress firewall, an authenticating proxy — set connections.grafana.allowPublicAccess=true to say so." $msg ) }}
      {{- end }}
    {{- end }}
  {{- else if eq $svcType "NodePort" }}
    {{- if not $acked }}
      {{- $errors = append $errors "grafana.service.type is NodePort, which opens a port on every node with no allowlist mechanism of its own — reachable by anything that can route to a node. Prefer an Ingress, or set connections.grafana.allowPublicAccess=true if node access is already restricted." }}
    {{- end }}
  {{- end }}

  {{- if ( include "mzmon.grafana.exposed" $ ) }}
    {{- if not ( ( include "mzmon.grafana.iniSection" ( dict "root" $ "name" "server" ) | fromYaml ).root_url | default "" ) }}
      {{- $warnings = append $warnings "Grafana is exposed but grafana.ini.server.root_url is unset, so it falls back to its own Service address. Share links, alert notification links, and OAuth redirect URIs are all built from that value, and all three break silently when it does not match the URL users actually reach." }}
    {{- end }}

    {{- /*
    Every `auth.*` section Grafana understands names a provider; `auth` itself
    holds cross-provider settings, and `auth.anonymous` grants access rather
    than establishing identity.
    */}}
    {{- $providers := list }}
    {{- range $section, $config := $ini }}
      {{- if and ( hasPrefix "auth." $section ) ( ne $section "auth.anonymous" ) ( kindIs "map" $config ) }}
        {{- if ( dig "enabled" true $config ) }}
          {{- $providers = append $providers $section }}
        {{- end }}
      {{- end }}
    {{- end }}
    {{- if not $providers }}
      {{- $warnings = append $warnings "Grafana is exposed with no identity provider configured, so the only account is the generated admin and the only credential is its password. Configure one under grafana.ini — any auth.* section Grafana supports — and map an IdP group claim onto Grafana roles with role_attribute_path so membership does the provisioning." }}
    {{- end }}

    {{- if ( include "mzmon.grafana.iniSection" ( dict "root" $ "name" "auth.anonymous" ) | fromYaml ).enabled }}
      {{- $msg := "grafana.ini has auth.anonymous enabled while Grafana is reachable from outside the cluster, so anyone who can reach it reads every dashboard and every datasource behind it without signing in." }}
      {{- if $acked }}
        {{- $warnings = append $warnings ( printf "%s connections.grafana.allowPublicAccess is set, so this is permitted." $msg ) }}
      {{- else }}
        {{- $errors = append $errors ( printf "%s Disable it, or set connections.grafana.allowPublicAccess=true if the exposure is deliberate and gated elsewhere." $msg ) }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate that a Grafana serving HTTPS has everything that has to agree with it.

Grafana terminating TLS moves several things at once, and each one left behind
fails differently: no certificate files and Grafana exits at startup, a
plaintext probe and the pod never turns Ready, a plaintext scrape and Grafana's
own metrics go missing, an `http://` `root_url` and every redirect after sign-in
lands on a port nothing answers. The `grafana-https` profile sets them together;
this catches a hand-written configuration that moved only some.

The other direction is a warning: an external certificate issued for a Grafana
that serves plain HTTP is presented by nothing.

Usage:
  {{- $res := include "mzmon.grafana.validate.https" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.https" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $server := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "server" ) | fromYaml }}
  {{- $protocol := $server.protocol | default "http" | toString }}
  {{- $https := eq ( include "mzmon.grafana.scheme" $ ) "https" }}
  {{- $certs := $.Values.certificates | default dict }}
  {{- $external := $certs.external | default dict }}
  {{- $existingSecret := $external.existingSecret | default "" | toString }}
  {{- $externalIssued := and $certs.enabled ( dig "issuerRef" "name" "" $external ) ( $external.dnsNames ) ( not $existingSecret ) }}
  {{- $externalSecret := printf "%s-grafana-external-tls" ( include "mzmon.fullname" $ ) }}
  {{- $mountsExternal := false }}
  {{- range $mount := ( dig "extraSecretMounts" list ( $.Values.grafana | default dict ) ) }}
    {{- if eq ( ( $mount | default dict ).secretName | default "" | toString ) $externalSecret }}
      {{- $mountsExternal = true }}
    {{- end }}
  {{- end }}

  {{- if $https }}
    {{- if or ( not $server.cert_file ) ( not $server.cert_key ) }}
      {{- $errors = append $errors ( printf "grafana.ini.server.protocol is %q but cert_file or cert_key is unset, so Grafana exits at startup with no certificate to serve. Point both at a mounted certificate; the grafana-https profile mounts %s at /etc/mzmon/grafana-external-tls." $protocol $externalSecret ) }}
    {{- end }}

    {{- range $probe := list "livenessProbe" "readinessProbe" "startupProbe" }}
      {{- $httpGet := ( include "mzmon.grafana.section" ( dict "root" $ "name" $probe ) | fromYaml ).httpGet }}
      {{- if and $httpGet ( ne ( $httpGet.scheme | default "HTTP" | toString | upper ) "HTTPS" ) }}
        {{- $errors = append $errors ( printf "Grafana serves HTTPS but grafana.%s.httpGet.scheme is %q, so the kubelet's plaintext request fails every time and the pod never passes the probe. Set grafana.%s.httpGet.scheme to HTTPS." $probe ( $httpGet.scheme | default "HTTP" ) $probe ) }}
      {{- end }}
    {{- end }}

    {{- $monitor := include "mzmon.grafana.section" ( dict "root" $ "name" "serviceMonitor" ) | fromYaml }}
    {{- if and $monitor.enabled ( ne ( $monitor.scheme | default "http" | toString | lower ) "https" ) }}
      {{- $errors = append $errors "Grafana serves HTTPS but grafana.serviceMonitor.scheme is http, so every scrape of Grafana's own metrics fails. Set grafana.serviceMonitor.scheme to https, and grafana.serviceMonitor.tlsConfig.serverName to the name on Grafana's certificate." }}
    {{- end }}

    {{- $rootURL := $server.root_url | default "" | toString }}
    {{- if hasPrefix "http://" $rootURL }}
      {{- $errors = append $errors ( printf "Grafana serves HTTPS but grafana.ini.server.root_url is %s. Grafana redirects to root_url after sign-in and builds every share and notification link from it, so each one points at a plaintext address nothing answers. Write it with https://." $rootURL ) }}
    {{- end }}

    {{- if not ( include "mzmon.grafana.iniSection" ( dict "root" $ "name" "security" ) | fromYaml ).cookie_secure }}
      {{- $warnings = append $warnings "Grafana serves HTTPS but grafana.ini.security.cookie_secure is not true, so browsers also send its session cookie over plain HTTP if anything ever serves Grafana's hostname that way. Set it to true." }}
    {{- end }}

    {{- if and $mountsExternal ( not $externalIssued ) ( ne $existingSecret $externalSecret ) }}
      {{- $errors = append $errors ( printf "Grafana mounts %s for its certificate, but nothing issues it: the chart renders that Certificate only with certificates.enabled, certificates.external.issuerRef.name and certificates.external.dnsNames all set. Grafana never starts without the Secret. If a Secret of that name already holds the certificate, name it in certificates.external.existingSecret." $externalSecret ) }}
    {{- end }}
  {{- else if $externalIssued }}
    {{- $warnings = append $warnings ( printf "certificates.external issues %s, but Grafana serves plain HTTP (grafana.ini.server.protocol is %q), so nothing presents the certificate. Apply the grafana-https profile to have Grafana serve it, or clear certificates.external if a load balancer or Ingress terminates TLS with a certificate of its own." $externalSecret $protocol ) }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate scheduling, disruption, and autoscaling for the bundled Grafana.

Usage:
  {{- $res := include "mzmon.grafana.validate.disruption" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.disruption" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $values := $.Values.grafana | default dict }}
  {{- $maxReplicas := int ( include "mzmon.grafana.maxReplicas" $ ) }}
  {{- $pdb := include "mzmon.grafana.section" ( dict "root" $ "name" "podDisruptionBudget" ) | fromYaml }}
  {{- $auto := include "mzmon.grafana.section" ( dict "root" $ "name" "autoscaling" ) | fromYaml }}
  {{- $requests := ( include "mzmon.grafana.section" ( dict "root" $ "name" "resources" ) | fromYaml ).requests | default dict }}

  {{- if and ( gt $maxReplicas 1 ) ( not $pdb ) }}
    {{- $warnings = append $warnings ( printf "Grafana can run up to %d replicas with no PodDisruptionBudget, so a node drain can evict all of them at once. Set grafana.podDisruptionBudget.maxUnavailable=1." $maxReplicas ) }}
  {{- end }}
  {{- if and $pdb.minAvailable ( le $maxReplicas 1 ) }}
    {{- $warnings = append $warnings "grafana.podDisruptionBudget sets minAvailable on a single replica, which permits no voluntary eviction at all, so node drains hang indefinitely. Use maxUnavailable: 1 instead; on a singleton it is a harmless no-op." }}
  {{- end }}

  {{- if $auto.enabled }}
    {{- if and $auto.targetCPU ( not $requests.cpu ) }}
      {{- $warnings = append $warnings "grafana.autoscaling.targetCPU is set but grafana.resources.requests.cpu is not. An HPA measures utilization against the request, so with no request there is no denominator and it never scales." }}
    {{- end }}
    {{- if and $auto.targetMemory ( not $requests.memory ) }}
      {{- $warnings = append $warnings "grafana.autoscaling.targetMemory is set but grafana.resources.requests.memory is not, so the HPA has nothing to measure utilization against." }}
    {{- end }}
  {{- end }}

  {{- if not $requests }}
    {{- $warnings = append $warnings "grafana.resources.requests is empty, so Grafana is BestEffort — first to be evicted under node pressure, and invisible to the scheduler when it packs the node. Set at least a CPU and memory request." }}
  {{- end }}

  {{- /*
  Grafana's unified alerting is not HA on its own: without gossip every replica
  evaluates every rule and notifies independently. This only affects rules
  created *in* Grafana — the Prometheus rules this chart ships are evaluated
  elsewhere and routed by Alertmanager — but unified alerting is on by default,
  so the trap is latent from the first rule someone writes.
  */}}
  {{- $haPeers := ( include "mzmon.grafana.iniSection" ( dict "root" $ "name" "unified_alerting" ) | fromYaml ).ha_peers | default "" }}
  {{- if and ( gt $maxReplicas 1 ) ( not $haPeers ) }}
    {{- $warnings = append $warnings ( printf "Grafana can run up to %d replicas with no gossip between them, so any Grafana-managed alert rule is evaluated by each replica and notifies %d times. Set grafana.headlessService=true and grafana.ini.unified_alerting.ha_peers, as the grafana-postgres profile does. Rules this chart ships are Prometheus rules and are unaffected." $maxReplicas $maxReplicas ) }}
  {{- end }}
  {{- /*
  `ha_peers` names the headless Service by DNS. Without it the name does not
  resolve, and a failed join is not a failed start — the replicas come up
  healthy and quietly duplicate every notification.
  */}}
  {{- if and $haPeers ( not ( dig "headlessService" false $values ) ) }}
    {{- $warnings = append $warnings "grafana.ini.unified_alerting.ha_peers is set but grafana.headlessService is false, so there is no headless Service for that name to resolve to. The replicas start healthy, never find each other, and each notifies separately. Set grafana.headlessService=true." }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate the bundled Grafana's security-relevant surface.

Usage:
  {{- $res := include "mzmon.grafana.validate.security" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.security" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $values := $.Values.grafana | default dict }}

  {{- if ( include "mzmon.grafana.section" ( dict "root" $ "name" "imageRenderer" ) | fromYaml ).enabled }}
    {{- $warnings = append $warnings "grafana.imageRenderer is enabled. The renderer is a headless Chromium that fetches URLs on Grafana's behalf, which makes it both a large attack surface and a server-side request forgery pivot into the cluster network. Leave it off in production and export panels client-side." }}
  {{- end }}

  {{- if not ( dig "assertNoLeakedSecrets" true $values ) }}
    {{- $warnings = append $warnings "grafana.assertNoLeakedSecrets is disabled, so nothing stops a database or OAuth secret being inlined into grafana.ini — which renders into a ConfigMap, visible in the release manifest and in helm get values. Re-enable it and use $__file{} or $__env{} expansion instead." }}
  {{- end }}

  {{- range $plugin := ( $values.plugins | default list ) }}
    {{- if not ( contains "@" $plugin ) }}
      {{- $warnings = append $warnings ( printf "grafana.plugins entry %q pins no version, so it is re-resolved from grafana.com on every pod start and can change underneath a pinned Grafana. Pin it as name@version, or bake the plugin into the image — which is also the only option on a hardened base image, since installing at start needs a shell." $plugin ) }}
    {{- end }}
  {{- end }}

  {{- /*
  A read-only root filesystem is safe only with the writable paths and the
  plugin setting `grafana.containerSecurityContext` in values.yaml describes.
  Each gap below breaks Grafana outright rather than degrading it, so they are
  errors, not warnings. The plugin setting leaves the pod Ready with every
  panel empty.

  The preinstall setting is read from the environment first, because Grafana
  does: a `GF_` variable overrides `grafana.ini`.
  */}}
  {{- $csc := include "mzmon.grafana.section" ( dict "root" $ "name" "containerSecurityContext" ) | fromYaml }}
  {{- $env := include "mzmon.grafana.section" ( dict "root" $ "name" "env" ) | fromYaml }}
  {{- $mounted := list }}
  {{- range $m := concat ( $values.extraEmptyDirMounts | default list ) ( $values.extraVolumeMounts | default list ) }}
    {{- if kindIs "map" $m }}
      {{- $mounted = append $mounted ( trimSuffix "/" ( toString $m.mountPath ) ) }}
    {{- end }}
  {{- end }}
  {{- $volumes := list }}
  {{- range $v := concat ( $values.extraEmptyDirMounts | default list ) ( $values.extraVolumes | default list ) }}
    {{- if kindIs "map" $v }}
      {{- $volumes = append $volumes ( toString $v.name ) }}
    {{- end }}
  {{- end }}

  {{- /*
  The subchart mounts an `emptyDir` named `tmp` at /tmp on its own, so a second
  one is a duplicate the API server rejects at apply time, after the render has
  succeeded.
  */}}
  {{- if or ( has "/tmp" $mounted ) ( has "tmp" $volumes ) }}
    {{- $errors = append $errors "grafana.extraEmptyDirMounts, grafana.extraVolumeMounts or grafana.extraVolumes adds a mount at /tmp or a volume named tmp. The Grafana subchart already mounts an emptyDir named tmp at /tmp, and the API server rejects a Deployment that has two. Remove the entry." }}
  {{- end }}

  {{- if $csc.readOnlyRootFilesystem }}
    {{- /*
    The image's entrypoint writes these profiles into the image itself, under
    `set -e`, so the container exits before Grafana starts.
    */}}
    {{- if and ( hasKey $env "GF_AWS_PROFILES" ) ( not ( has "/usr/share/grafana/.aws" $mounted ) ) }}
      {{- $errors = append $errors "grafana.env.GF_AWS_PROFILES is set on a read-only root filesystem. The Grafana image's entrypoint writes those profiles to /usr/share/grafana/.aws/credentials before starting Grafana and exits when it cannot, so the pod crash-loops. Mount an emptyDir there through grafana.extraEmptyDirMounts, or authenticate CloudWatch with the pod's own identity instead." }}
    {{- end }}

    {{- $plugins := include "mzmon.grafana.iniSection" ( dict "root" $ "name" "plugins" ) | fromYaml }}
    {{- $autoUpdate := dig "preinstall_auto_update" true $plugins }}
    {{- if hasKey $env "GF_PLUGINS_PREINSTALL_AUTO_UPDATE" }}
      {{- $autoUpdate = index $env "GF_PLUGINS_PREINSTALL_AUTO_UPDATE" }}
    {{- end }}
    {{- $disabled := dig "preinstall_disabled" false $plugins }}
    {{- if hasKey $env "GF_PLUGINS_PREINSTALL_DISABLED" }}
      {{- $disabled = index $env "GF_PLUGINS_PREINSTALL_DISABLED" }}
    {{- end }}
    {{- if and ( ne ( toString $autoUpdate ) "false" ) ( ne ( toString $disabled ) "true" ) }}
      {{- $errors = append $errors "grafana.containerSecurityContext.readOnlyRootFilesystem is true but grafana.ini.plugins.preinstall_auto_update is not false. At every start Grafana tries to update each bundled datasource, Prometheus and Loki included, to the newest release on grafana.com. It unloads the bundled copy, fails to delete it from the read-only image, and leaves that datasource unloaded until the next restart. Set preinstall_auto_update: false, as the chart does, or preinstall_disabled: true." }}
    {{- end }}
  {{- else }}
    {{- $warnings = append $warnings "grafana.containerSecurityContext.readOnlyRootFilesystem is not true. Grafana needs to write only to its storage and search volumes and to /tmp, which the chart mounts, so a writable root filesystem is attack surface with no use." }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate the Grafana datasource configuration.

Usage:
  {{- $res := include "mzmon.grafana.validate.datasources" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.datasources" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $ds := $.Values.connections.datasources }}

  {{- if $ds.enabled }}
    {{- /*
    The dashboards resolve `${metricsDatasource}` to the instance's default
    Prometheus-type datasource. Without one, every panel is silently empty.
    */}}
    {{- if and ( include "mzmon.grafana.datasource.enabled" ( dict "root" $ "name" "thanos" ) ) ( not $ds.thanos.isDefault ) }}
      {{- $warnings = append $warnings "connections.datasources.thanos.isDefault is disabled; the bundled dashboards render empty unless another Prometheus datasource is the default in Grafana." }}
    {{- end }}

    {{- /*
    An explicit `timeInterval` replaces the chart's, which is the slowest scrape
    the pipeline runs. Shorter than that, `$__rate_interval` over those metrics
    holds one sample and `rate()` draws nothing. Faster scrapes elsewhere are
    harmless, and slower ones the render cannot see, so this is the one case
    worth naming.
    */}}
    {{- if ( include "mzmon.grafana.datasource.enabled" ( dict "root" $ "name" "thanos" ) ) }}
      {{- $set := dig "jsonData" "timeInterval" "" ( $ds.thanos | default dict ) | toString }}
      {{- $floor := include "mzmon.grafana.thanos.timeInterval" $ }}
      {{- $setSeconds := include "mzmon.alloyGateway.provider.seconds" $set }}
      {{- $floorSeconds := include "mzmon.alloyGateway.provider.seconds" $floor }}
      {{- if and $setSeconds $floorSeconds ( lt ( atoi $setSeconds ) ( atoi $floorSeconds ) ) }}
        {{- $warnings = append $warnings ( printf "connections.datasources.thanos.jsonData.timeInterval is %s, shorter than the slowest scrape the pipeline runs (%s, from pipeline.metrics.kubelet.scrapeInterval and pipeline.metrics.kubeProxy.scrapeInterval). Grafana sizes $__rate_interval from it, so rate() over cAdvisor and kube-proxy metrics holds one sample per window and those panels draw scattered points or nothing. Drop the override to use the chart's value." $set $floor ) }}
      {{- end }}
    {{- end }}

    {{- if ( include "mzmon.grafana.datasource.enabled" ( dict "root" $ "name" "loki" ) ) }}
      {{- $tenant := include "mzmon.grafana.loki.tenant" $ }}
      {{- /*
      One datasource carries one tenant header. Any non-static tenancy spreads
      logs across tenants that a single datasource cannot read.
      */}}
      {{- $modes := ( values $.Values.pipeline.logging.tenancy.tenantMap ) | uniq | sortAlpha }}
      {{- if ne ( join "," $modes ) "static" }}
        {{- if kindIs "invalid" $.Values.connections.datasources.loki.tenant }}
          {{- $warnings = append $warnings ( printf "pipeline.logging.tenancy.tenantMap is not uniformly \"static\" (%s), so logs are spread across tenants; the Loki datasource reads only %q. Set connections.datasources.loki.tenant, or add a datasource per tenant." ( join ", " $modes ) $tenant ) }}
        {{- end }}
      {{- else if not $tenant }}
        {{- $warnings = append $warnings "connections.datasources.loki.tenant is empty; reads fail with \"no org id\" unless Loki runs with auth_enabled: false." }}
      {{- end }}
    {{- end }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Validate the NetworkPolicy on the bundled Grafana.

The subchart's policy template is unusually rigid — one ingress rule, on
`service.targetPort`, and no way to add a second port through values — so most
of what can go wrong here is a combination that renders an object which enforces
nothing, or one that quietly closes a port something else needs.

Usage:
  {{- $res := include "mzmon.grafana.validate.networkPolicy" $ | fromYaml }}
*/}}
{{- define "mzmon.grafana.validate.networkPolicy" }}
  {{- $errors := list }}
  {{- $warnings := list }}
  {{- $np := $.Values.grafana.networkPolicy | default dict }}

  {{- if $np.enabled }}
    {{- $egress := $np.egress | default dict }}
    {{- /* policyTypes is built from these two flags alone. With both off the
           chart emits a NetworkPolicy with no policy types and no rules: a real
           object, selecting Grafana's pods, enforcing nothing. */}}
    {{- if and ( not $np.ingress ) ( not $egress.enabled ) }}
      {{- $errors = append $errors "grafana.networkPolicy.enabled is on but both grafana.networkPolicy.ingress and grafana.networkPolicy.egress.enabled are off, so the rendered policy has no policy types and no rules. It would be created and enforce nothing. Turn one of them on, or set grafana.networkPolicy.enabled=false." }}
    {{- end }}

    {{- if and ( not $np.allowExternal ) ( not $np.explicitNamespacesSelector ) ( not $np.explicitIpBlocks ) }}
      {{- /* Without either escape hatch the only permitted sources are pods
             carrying the chart's client label, which nothing in this release
             sets. An ingress controller in another namespace is the usual
             casualty, and Grafana simply stops answering. */}}
      {{- $warnings = append $warnings "grafana.networkPolicy.allowExternal is off with neither explicitNamespacesSelector nor explicitIpBlocks set, so the only sources allowed in are pods labelled `<fullname>-client: \"true\"` in Grafana's own namespace. An ingress controller, a load balancer, or `kubectl port-forward` would all be denied." }}
    {{- end }}

    {{- /* The subchart's policy opens `service.targetPort` and nothing else, so
           on its own it closes the alerting gossip port on the very pods that
           need it. `templates/networkpolicies.yaml` renders the missing rule
           alongside; this fires when that supplement has been turned off and the
           gap is real again. Read through `mzmon.grafana.iniSection`, which
           tolerates a nulled `grafana.ini` section — `dig` does not. */}}
    {{- if $np.ingress }}
      {{- $haPeers := ( include "mzmon.grafana.iniSection" ( dict "root" $ "name" "unified_alerting" ) | fromYaml ).ha_peers | default "" }}
      {{- if and $haPeers ( not ( include "mzmon.networkPolicy.grafanaGossip.enabled" $ ) ) }}
        {{- $warnings = append $warnings "grafana.ini.unified_alerting.ha_peers is set but networkPolicies.grafanaGossip is off, and grafana.networkPolicy only ever opens service.targetPort. Port 9094 stays closed, the replicas never find each other, and every Grafana-managed alert notifies once per replica. Turn networkPolicies.grafanaGossip back on, or supply an equivalent policy of your own." }}
      {{- end }}
    {{- end }}
  {{- else }}
    {{- $warnings = append $warnings "grafana.networkPolicy.enabled is recommended in production." }}
  {{- end }}

  {{- /* final output */}}
  {{- dict "errors" $errors "warnings" $warnings | toYaml }}
{{- end }}

{{- /*
Render a datasource's TLS settings into the pair Grafana actually reads.

Grafana splits one logical setting across two places and names neither of them
after TLS in an obvious way:

  * `jsonData.tlsAuthWithCACert` / `tlsAuth` / `tlsSkipVerify` / `serverName`
    are the switches, and
  * `secureJsonData.tlsCACert` / `tlsClientCert` / `tlsClientKey` carry the PEM.

The PEM is never written inline here. It comes from a Secret through the
`GrafanaDatasource` CRD's `valuesFrom`, so the material stays in a Secret and the
rendered manifest carries a reference rather than a certificate.

**`valuesFrom` substitutes into a placeholder; it does not create the field.**
grafana-operator replaces a `${...}` token found at `targetPath`, so a
`valuesFrom` entry whose target path does not already exist in the datasource
body is silently dropped — the datasource applies cleanly, `secureJsonFields`
simply never gains the key, and the first symptom is
`x509: certificate signed by unknown authority` from a datasource that looks
correctly configured in the CR. Every reference below therefore emits its
placeholder alongside. Found on a live cluster.

**This hop does not renew like the others.** Grafana stores what it is given in
its own database, so new material takes effect when grafana-operator
re-provisions the datasource — on `resyncPeriod`, not on the certificate's
renewal. That is a property of Grafana's provisioning model, not something the
chart can route around, and it is the reason the docs call this hop out
separately.

Returns `{jsonData: {...}, secureJsonData: {...}, valuesFrom: [...]}`; the caller
merges all three.

Usage:
  {{- $tls := include "mzmon.grafana.datasource.tls" ( dict "root" $ "name" "loki" "url" $url ) | fromYaml }}
*/}}
{{- define "mzmon.grafana.datasource.tls" }}
  {{- $root := .root | required ".root must be specified" }}
  {{- $name := .name | required ".name must be specified" }}
  {{- $url := .url | default "" }}
  {{- $cfg := dig "datasources" $name "tls" dict ( $root.Values.connections | default dict ) }}

  {{- /* Unset follows the URL scheme, so moving a URL to https is one edit
         rather than two, and the two cannot disagree. */}}
  {{- $enabled := $cfg.enabled }}
  {{- if typeIs "<nil>" $enabled }}
    {{- $enabled = hasPrefix "https://" $url }}
  {{- end }}

  {{- $jsonData := dict }}
  {{- $secureJsonData := dict }}
  {{- $valuesFrom := list }}

  {{- if $enabled }}
    {{- $caSecret := $cfg.caSecret | default dict }}
    {{- $jsonData = merge $jsonData ( dict "tlsAuthWithCACert" true ) }}
    {{- /* **The placeholder has to be the Secret *key*, not a name of our
           choosing.** grafana-operator substitutes `${<key>}` — the key from the
           `secretKeyRef`, verbatim, dots and all — and leaves anything else
           alone. A mnemonic token like `${tlsCACert}` therefore reaches Grafana
           unsubstituted, is stored as a literal, and every query fails with
           "Unable to load TLS certificate". Measured on operator v5.24.0: the CR
           is accepted, the operator logs nothing, and `secureJsonFields` reports
           `tlsCACert: true` — so the only symptom is at query time.

           Inline still wins when both are given: `caPem` needs no operator
           involvement at all. But `caSecret` is the better default where the
           caller can use it, because an inlined copy goes stale when the CA
           rotates and a reference does not. */}}
    {{- if $cfg.caPem }}
      {{- $secureJsonData = merge $secureJsonData ( dict "tlsCACert" $cfg.caPem ) }}
    {{- else if $caSecret.name }}
      {{- $caKey := $caSecret.key | default "ca.crt" }}
      {{- /* Templated like the URL beside it, so a profile can name a Secret
             whose name depends on the release — `mzmon.certificates.secretName`
             for one. Without it a profile can move a datasource to https but
             cannot say what to trust, which leaves the operator to supply by
             hand the one value the chart already knows. */}}
      {{- $caName := tpl $caSecret.name $root }}
      {{- $secureJsonData = merge $secureJsonData ( dict "tlsCACert" ( printf "${%s}" $caKey ) ) }}
      {{- $valuesFrom = append $valuesFrom ( dict
          "targetPath" "secureJsonData.tlsCACert"
          "valueFrom" ( dict "secretKeyRef" ( dict
            "name" $caName
            "key" $caKey ) ) ) }}
    {{- end }}

    {{- $client := $cfg.clientCert | default dict }}
    {{- if $client.secretName }}
      {{- $certKey := $client.certKey | default "tls.crt" }}
      {{- $keyKey := $client.keyKey | default "tls.key" }}
      {{- /* Same rule as the CA above. Distinct keys are required rather than
             merely conventional: two targets sharing one placeholder would both
             receive whichever value the operator substituted last. */}}
      {{- if eq $certKey $keyKey }}
        {{- fail ( printf "connections.datasources.%s.tls.clientCert sets certKey and keyKey to the same key (%q). grafana-operator substitutes by key name, so both the certificate and the private key would resolve to the same value." $name $certKey ) }}
      {{- end }}
      {{- $jsonData = merge $jsonData ( dict "tlsAuth" true ) }}
      {{- $secureJsonData = merge $secureJsonData ( dict
          "tlsClientCert" ( printf "${%s}" $certKey )
          "tlsClientKey" ( printf "${%s}" $keyKey ) ) }}
      {{- $clientName := tpl $client.secretName $root }}
      {{- $valuesFrom = append $valuesFrom ( dict
          "targetPath" "secureJsonData.tlsClientCert"
          "valueFrom" ( dict "secretKeyRef" ( dict
            "name" $clientName
            "key" $certKey ) ) ) }}
      {{- $valuesFrom = append $valuesFrom ( dict
          "targetPath" "secureJsonData.tlsClientKey"
          "valueFrom" ( dict "secretKeyRef" ( dict
            "name" $clientName
            "key" $keyKey ) ) ) }}
    {{- end }}

    {{- with $cfg.serverName }}
      {{- $jsonData = merge $jsonData ( dict "serverName" . ) }}
    {{- end }}
  {{- end }}

  {{- dict "jsonData" $jsonData "secureJsonData" $secureJsonData "valuesFrom" $valuesFrom | toYaml }}
{{- end }}
