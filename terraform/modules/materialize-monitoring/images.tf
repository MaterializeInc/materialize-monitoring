# Images: where they are pulled from, which build they are, and the pull secret.
#
# The chart ships each of these as an overlay under `profiles/registry/`, with a
# placeholder where a Helm caller edits in their own value. This file fills in
# the placeholders from the module's inputs, so the list of image keys stays in
# the chart, next to the subchart versions it is coupled to. A subchart that
# adds or renames an image key changes the profile and nothing here.
#
# Each profile is decoded and re-encoded as JSON before any substitution. That
# drops the comments, which quote the placeholders, and gives every string one
# spelling whatever quoting the YAML used. JSON encoding escapes `<` and `>`, so
# each search string is JSON-encoded the same way rather than written out.
#
# `make terraform-render` asserts that no placeholder reaches a rendered image,
# that no image stays on a mapped registry, and that every pod carries the pull
# secrets.

locals {
  registry_profile_dir = "${local.profile_dir}/registry"

  # Only the profiles the inputs select, so an install that sets none of them
  # reads no file.
  registry_profile_json = {
    for name in distinct(concat(
      local.mirror_enabled ? ["mirror"] : [],
      local.hardened_registry == null ? [] : [local.hardened_vendor],
      length(var.image_pull_secrets) == 0 ? [] : ["pull-secret"],
    )) : name => jsonencode(yamldecode(file("${local.registry_profile_dir}/${name}.values.yaml")))
  }

  # ----------------------------------------------------------------------------
  # Registry mapping
  # ----------------------------------------------------------------------------
  # The registries the chart's default images come from, and the placeholder
  # `mirror.values.yaml` uses for each. Coupled to that file's `_mirror` block.
  mirror_placeholders = {
    "docker.io"       = "<REGISTRY>/dockerhub"
    "quay.io"         = "<REGISTRY>/quay"
    "registry.k8s.io" = "<REGISTRY>/registry-k8s-io"
    "ghcr.io"         = "<REGISTRY>/ghcr"
  }

  # A registry the caller left out maps to itself, so its images stay where the
  # chart has them.
  mirror_targets = {
    for host, placeholder in local.mirror_placeholders :
    host => lookup(var.image_registries, host, host)
  }

  # Only when a default registry is mapped. Mapping `cgr.dev` alone touches the
  # Chainguard profile and none of the default images.
  mirror_enabled = anytrue([
    for host in keys(local.mirror_placeholders) : contains(keys(var.image_registries), host)
  ])

  mirror_documents = [
    for name, text in local.registry_profile_json :
    yamlencode({
      # `_mirror` only holds the profile's YAML anchors.
      for key, value in jsondecode(
        replace(replace(replace(replace(text,
          local.json_fragment[local.mirror_placeholders["docker.io"]], local.json_fragment[local.mirror_targets["docker.io"]]),
          local.json_fragment[local.mirror_placeholders["quay.io"]], local.json_fragment[local.mirror_targets["quay.io"]]),
          local.json_fragment[local.mirror_placeholders["registry.k8s.io"]], local.json_fragment[local.mirror_targets["registry.k8s.io"]]),
        local.json_fragment[local.mirror_placeholders["ghcr.io"]], local.json_fragment[local.mirror_targets["ghcr.io"]])
      ) : key => value if key != "_mirror"
    }) if name == "mirror"
  ]

  # ----------------------------------------------------------------------------
  # Hardened images
  # ----------------------------------------------------------------------------
  # The registry each vendor profile names. A profile names one registry, so one
  # entry of `image_registries` can apply to it.
  hardened_vendor_registries = {
    "chainguard"             = "cgr.dev"
    "docker-hardened-images" = "docker.io"
  }

  hardened_vendor   = try(var.hardened_images.vendor, null)
  hardened_registry = try(local.hardened_vendor_registries[local.hardened_vendor], null)
  # The vendor's registry, or where `image_registries` says to pull it from.
  hardened_registry_target = (
    local.hardened_registry == null ? null : lookup(var.image_registries, local.hardened_registry, local.hardened_registry)
  )

  # The registry appears in two shapes: alone, under a `registry` key, and as
  # the prefix of a `repository` on the subcharts that have no `registry` key.
  # Both are matched from the opening quote, so a registry named inside a longer
  # string is left alone.
  hardened_documents = [
    for name, text in local.registry_profile_json :
    yamlencode(jsondecode(
      replace(replace(replace(text,
        local.json_fragment["<ORG>"], local.json_fragment[var.hardened_images.organization]),
        "\"${local.json_fragment[local.hardened_registry]}\"", "\"${local.json_fragment[local.hardened_registry_target]}\""),
      "\"${local.json_fragment[local.hardened_registry]}/", "\"${local.json_fragment[local.hardened_registry_target]}/")
    )) if name == local.hardened_vendor
  ]

  # ----------------------------------------------------------------------------
  # Pull secrets
  # ----------------------------------------------------------------------------
  # `pull-secret.values.yaml` names one placeholder Secret under every key a
  # subchart reads. Each of those one-entry lists becomes the caller's list. The
  # lists come in two shapes, because the postgres-exporter's key takes bare
  # names where every other takes `{name: ...}` maps.
  pull_secret_documents = [
    for name, text in local.registry_profile_json :
    yamlencode(jsondecode(replace(replace(text,
      jsonencode([{ name = "<REPLACE-ME>" }]), jsonencode([for secret in var.image_pull_secrets : { name = secret }])),
    jsonencode(["<REPLACE-ME>"]), jsonencode(var.image_pull_secrets))))
    if name == "pull-secret"
  ]

  # ----------------------------------------------------------------------------
  # Composition
  # ----------------------------------------------------------------------------
  # Every string substituted above, as it reads inside JSON text: encoded, with
  # the surrounding quotes removed.
  json_fragment = {
    for raw in distinct(concat(
      values(local.mirror_placeholders),
      values(local.mirror_targets),
      ["<ORG>"],
      compact([
        try(var.hardened_images.organization, null),
        local.hardened_registry,
        local.hardened_registry_target,
      ]),
    )) : raw => trimsuffix(trimprefix(jsonencode(raw), "\""), "\"")
  }

  # The mapping first and the vendor profile after it. The vendor then wins on
  # every image it publishes, and the mapping still covers the images it leaves
  # upstream, such as Alloy.
  image_documents = concat(
    local.mirror_documents,
    local.hardened_documents,
    local.pull_secret_documents,
  )
}
