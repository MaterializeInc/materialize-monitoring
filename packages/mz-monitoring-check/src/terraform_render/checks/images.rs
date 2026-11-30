// Copyright Materialize, Inc. and contributors. All rights reserved.
//
// Use of this software is governed by the Business Source License
// included in the LICENSE file.
//
// As of the Change Date specified in that file, in accordance with
// the Business Source License, use of this software will be governed
// by the Apache License, Version 2.0.

//! `images`: the registry mapping, the hardened-image vendor and the pull
//! secrets reach every pod.
//!
//! The module fills these in from the chart's `profiles/registry/` overlays (see
//! `images.tf`), and each one fails silently. An image key the overlay misses
//! keeps pulling from the registry the caller mapped away from. A placeholder the
//! module does not recognize renders as an image nobody publishes. A pull-secret
//! key a subchart does not read leaves that subchart pulling anonymously. All
//! three install cleanly and surface later as `ImagePullBackOff`, or as a pull
//! from the internet on a cluster that was meant to have none.
//!
//! So the assertions read the rendered pods rather than the composed values.
//!
//! The Chainguard overlay adds a fourth. It names a release line for each image
//! where the chart pins a patch. Renovate moves that line with the chart's pin,
//! through an annotation that drops out without an error once it stops
//! matching. The install then runs the release the chart left, until Chainguard
//! stops publishing it.

use std::collections::BTreeSet;

use anyhow::{Context, Result};
use serde_json::Value;

use super::report;
use crate::terraform_render::ctx::{Ctx, merge};

const HINT: &str = "See images.tf and the chart's profiles/registry/ overlays.";

/// The inputs this module covers.
const INPUTS: &[&str] = &["image_registries", "hardened_images", "image_pull_secrets"];

/// Whether the example sets any of them.
pub fn declared(ctx: &Ctx) -> bool {
    INPUTS.iter().any(|input| ctx.declares(input))
}

/// Whether the example selects Chainguard's images.
pub fn chainguard(ctx: &Ctx) -> bool {
    ctx.declared_at("hardened_images", "vendor")
        .and_then(Value::as_str)
        == Some("chainguard")
}

/// No overlay placeholder reaches an image reference or a pull-secret name.
///
/// Every placeholder in the overlays is written in angle brackets, which are
/// valid in neither.
pub fn no_placeholder_survives(ctx: &Ctx) -> Result<()> {
    let mut problems = Vec::new();
    for pod in pods(ctx) {
        for image in pod.images() {
            if image.contains('<') {
                problems.push(format!("{} runs {image:?}", pod.id));
            }
        }
        for secret in pod.pull_secrets() {
            if secret.contains('<') {
                problems.push(format!("{} names the pull secret {secret:?}", pod.id));
            }
        }
    }
    report(problems, HINT)
}

/// No image stays on a registry the example mapped, and every target is in use.
pub fn registries_are_mapped(ctx: &Ctx) -> Result<()> {
    let mapping = ctx
        .declared("image_registries")
        .and_then(Value::as_object)
        .context("image_registries is not a map")?;

    let mut problems = Vec::new();
    let mut used = BTreeSet::new();
    for pod in pods(ctx) {
        for image in pod.images() {
            if mapping.contains_key(registry_of(image)) {
                problems.push(format!("{} still pulls {image:?}", pod.id));
            }
            for target in mapping.values().filter_map(Value::as_str) {
                if image.starts_with(&format!("{target}/")) {
                    used.insert(target);
                }
            }
        }
    }
    // A target no image uses means the mapping for that registry never composed,
    // or the example maps a registry the chart no longer pulls from.
    for (host, target) in mapping {
        let target = target.as_str().unwrap_or_default();
        if !used.contains(target) {
            problems.push(format!(
                "no image is pulled from {target:?}, the target for {host}"
            ));
        }
    }
    report(problems, HINT)
}

/// The vendor's images run under the declared organization.
///
/// At least one, rather than all: each vendor leaves some images upstream, and
/// which ones is the overlay's business. A reference the module failed to fill
/// in is caught by [`no_placeholder_survives`].
pub fn hardened_vendor_is_selected(ctx: &Ctx) -> Result<()> {
    let want = hardened_prefix(ctx)?;
    let hardened = pods(ctx)
        .flat_map(|pod| pod.images().collect::<Vec<_>>())
        .filter(|image| image.starts_with(&want))
        .count();
    let mut problems = Vec::new();
    if hardened == 0 {
        problems.push(format!(
            "hardened_images is declared, but no image is pulled from {want}*"
        ));
    }
    report(problems, HINT)
}

/// Every Chainguard image a pod runs is tagged with a release line.
///
/// Chainguard keeps only the newest patch of a line, so a patch tag inherited
/// from the chart stops resolving. An image the overlay names without a tag
/// inherits one.
pub fn chainguard_tags_are_release_lines(ctx: &Ctx) -> Result<()> {
    let want = hardened_prefix(ctx)?;
    let mut problems = Vec::new();
    for pod in pods(ctx) {
        for image in pod.images().filter(|image| image.starts_with(&want)) {
            let tag = image.rsplit_once(':').map_or("", |(_, tag)| tag);
            if release_line(tag).is_none_or(|(line, _)| line != tag) {
                problems.push(format!("{} runs {image:?}", pod.id));
            }
        }
    }
    report(
        problems,
        "Set a release-line `tag`, such as \"v0.42\", for the image in \
         profiles/registry/chainguard.values.yaml.",
    )
}

/// No Chainguard release line is behind the chart's pin for the same image.
///
/// A line ahead of the pin passes: that is how the overlay names an image whose
/// pinned line Chainguard no longer publishes. An image the chart pins no tag
/// for has nothing to compare against.
pub fn chainguard_tags_follow_the_chart(ctx: &Ctx) -> Result<()> {
    let want = hardened_prefix(ctx)?;
    let mut composed = Value::Null;
    for document in ctx.value_documents() {
        merge(&mut composed, document);
    }
    let mut images = Vec::new();
    image_blocks(&composed, String::new(), &mut images);

    let mut problems = Vec::new();
    for (path, block) in images {
        let field = |key| block.get(key).and_then(Value::as_str);
        let reference = match (field("registry"), field("repository")) {
            (Some(registry), Some(repository)) => format!("{registry}/{repository}"),
            (None, Some(repository)) => repository.to_owned(),
            _ => continue,
        };
        if !reference.starts_with(&want) {
            continue;
        }
        let pinned = ctx
            .chart_default(&format!("{path}.tag"))
            .and_then(Value::as_str)
            .and_then(release_line);
        let Some((pinned_line, pinned_version)) = pinned else {
            continue;
        };
        let tag = field("tag").unwrap_or_default();
        if release_line(tag).is_none_or(|(_, version)| version < pinned_version) {
            problems.push(format!(
                "{path}.tag is {tag:?}, and the chart pins the {pinned_line} line"
            ));
        }
    }
    report(
        problems,
        "Move the `tag` in profiles/registry/chainguard.values.yaml to the chart's release line, \
         after `chainctl images catalog --name IMAGE --all-tags` shows Chainguard publishes it.",
    )
}

/// Every pod names every declared pull secret.
pub fn pull_secrets_reach_every_pod(ctx: &Ctx) -> Result<()> {
    let want: Vec<&str> = ctx
        .declared("image_pull_secrets")
        .and_then(Value::as_array)
        .context("image_pull_secrets is not a list")?
        .iter()
        .filter_map(Value::as_str)
        .collect();

    let mut problems = Vec::new();
    for pod in pods(ctx) {
        let got: Vec<&str> = pod.pull_secrets().collect();
        let missing: Vec<&str> = want
            .iter()
            .copied()
            .filter(|name| !got.contains(name))
            .collect();
        if !missing.is_empty() {
            problems.push(format!("{} is missing {}", pod.id, missing.join(", ")));
        }
    }
    report(
        problems,
        "A subchart reads a pull-secret key that profiles/registry/pull-secret.values.yaml does \
         not set.",
    )
}

/// Where the declared vendor's images are pulled from: registry, organization,
/// and the vendor's image-name prefix.
fn hardened_prefix(ctx: &Ctx) -> Result<String> {
    let vendor = ctx
        .declared_at("hardened_images", "vendor")
        .and_then(Value::as_str)
        .context("hardened_images.vendor is not a string")?;
    let organization = ctx
        .declared_at("hardened_images", "organization")
        .and_then(Value::as_str)
        .context("hardened_images.organization is not a string")?;
    let (registry, image_prefix) = match vendor {
        "chainguard" => ("cgr.dev", ""),
        "docker-hardened-images" => ("docker.io", "dhi-"),
        other => anyhow::bail!("no expectation for the hardened_images vendor {other:?}"),
    };
    // Where the example's own mapping sends that registry, if it maps it.
    // Read with `get`: a registry name holds dots, which `declared_at` splits on.
    let registry = ctx
        .declared("image_registries")
        .and_then(|mapping| mapping.get(registry))
        .and_then(Value::as_str)
        .unwrap_or(registry);
    Ok(format!("{registry}/{organization}/{image_prefix}"))
}

/// Every map in `values` that names an image `repository`, with its dotted path.
fn image_blocks<'a>(values: &'a Value, path: String, found: &mut Vec<(String, &'a Value)>) {
    let Some(map) = values.as_object() else {
        return;
    };
    if map.get("repository").is_some_and(Value::is_string) {
        found.push((path.clone(), values));
    }
    for (key, value) in map {
        let child = if path.is_empty() {
            key.clone()
        } else {
            format!("{path}.{key}")
        };
        image_blocks(value, child, found);
    }
}

/// The release line a version tag belongs to, in the tag's own spelling, and
/// its major and minor numbers: `v0.42` and `(0, 42)` for `v0.42.5-distroless`.
fn release_line(tag: &str) -> Option<(&str, (u64, u64))> {
    let version = tag.strip_prefix('v').unwrap_or(tag);
    let digits = |text: &str| text.bytes().take_while(u8::is_ascii_digit).count();
    let major = digits(version);
    let minor = digits(version.get(major + 1..)?);
    if major == 0 || minor == 0 || version.as_bytes()[major] != b'.' {
        return None;
    }
    let line = major + 1 + minor;
    // After the line comes the end of the tag, a patch, or a variant suffix.
    if !matches!(version.as_bytes().get(line), None | Some(b'.' | b'-')) {
        return None;
    }
    Some((
        &tag[..tag.len() - version.len() + line],
        (
            version[..major].parse().ok()?,
            version[major + 1..line].parse().ok()?,
        ),
    ))
}

/// One rendered pod template.
struct Pod<'a> {
    id: String,
    spec: &'a Value,
}

impl<'a> Pod<'a> {
    /// The image of every container, init containers included.
    fn images(&self) -> impl Iterator<Item = &'a str> {
        ["initContainers", "containers"]
            .into_iter()
            .filter_map(|field| self.spec.get(field)?.as_array())
            .flatten()
            .filter_map(|container| container.get("image")?.as_str())
    }

    fn pull_secrets(&self) -> impl Iterator<Item = &'a str> {
        self.spec
            .get("imagePullSecrets")
            .and_then(Value::as_array)
            .into_iter()
            .flatten()
            .filter_map(|secret| secret.get("name")?.as_str())
    }
}

/// Every pod template in the release, hook Jobs included.
///
/// The hooks matter as much as the workloads: the `pre-delete` cleanup Job
/// hangs `helm uninstall` when it cannot pull its image.
fn pods(ctx: &Ctx) -> impl Iterator<Item = Pod<'_>> {
    ctx.rendered.iter().filter_map(|doc| {
        let path = match doc.kind() {
            "Deployment" | "StatefulSet" | "DaemonSet" | "Job" => "spec.template.spec",
            "CronJob" => "spec.jobTemplate.spec.template.spec",
            "Pod" => "spec",
            _ => return None,
        };
        Some(Pod {
            id: doc.id(),
            spec: doc.get(path)?,
        })
    })
}

/// The registry an image reference pulls from.
///
/// The first path segment is a registry only when it looks like a host. A
/// reference without one, such as `library/busybox`, is Docker Hub's.
fn registry_of(image: &str) -> &str {
    match image.split_once('/') {
        Some((first, _)) if first.contains(['.', ':']) || first == "localhost" => first,
        _ => "docker.io",
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn registry_is_the_first_segment_only_when_it_is_a_host() {
        assert_eq!(registry_of("quay.io/thanos/thanos:v0.42.5"), "quay.io");
        assert_eq!(registry_of("localhost:5000/loki:3"), "localhost:5000");
        assert_eq!(registry_of("grafana/loki:3.7.10"), "docker.io");
        assert_eq!(registry_of("busybox"), "docker.io");
        assert_eq!(
            registry_of("registry.example.com/dockerhub/grafana/loki:3.7.10"),
            "registry.example.com"
        );
    }

    #[test]
    fn release_line_keeps_the_spelling_and_drops_the_patch() {
        assert_eq!(release_line("v0.42.5"), Some(("v0.42", (0, 42))));
        assert_eq!(release_line("13.3"), Some(("13.3", (13, 3))));
        assert_eq!(release_line("1.31.9-alpine-slim"), Some(("1.31", (1, 31))));
        assert_eq!(release_line("v1.36"), Some(("v1.36", (1, 36))));
        assert_eq!(release_line("latest"), None);
        assert_eq!(release_line("v2"), None);
        assert_eq!(release_line(""), None);
        assert_eq!(release_line("1.x"), None);
    }

    #[test]
    fn release_lines_order_by_number_not_by_text() {
        let version = |tag| release_line(tag).map(|(_, version)| version);
        assert!(version("v0.9") < version("v0.10"));
        assert!(version("1.12.1") < version("v1.13"));
        assert_eq!(version("v1.36"), version("1.36.5"));
    }
}
