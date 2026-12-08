//! Holds the secret filter's shadow branch to storing only the lines its own
//! filter redacted.
//!
//! The shadow instance writes a placeholder no other component writes, and
//! `secretfilterShadow` keeps a copy only if it carries that placeholder. So
//! text the original line already carried can't pass for a redaction: the card
//! number placeholder `inputPrefilter` writes, a placeholder from a filter
//! upstream, or the log line in which Loki records a query that searched for
//! `<redacted:`. A kept copy is rewritten to the placeholder the ingest
//! instances write.
//!
//! This test runs the shadow instance and `secretfilterShadow` from
//! `gateway.yaml` on `alloy run`. It skips when `alloy` is not on `PATH`, unless
//! `MZMON_REQUIRE_ALLOY` is set, as it is in the CI job that pins the binary.

mod common;

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use common::alloy::{
    Alloy, alloy_available, counter, gateway_block, http, label_set, logfmt_fields, refs,
};
use mzmon_lib::alloy::ast::AttributeValue;

struct Fixture {
    id: &'static str,
    line: &'static str,
    /// The stored copy, or `None` where the branch must drop it.
    kept: Option<&'static str>,
}

const FIXTURES: &[Fixture] = &[
    Fixture {
        id: "credential",
        line: "level=info msg=connecting url=postgres://materialize:Hunter2-not-real@mzmon-metadata-db:5432/materialize",
        kept: Some(
            "level=info msg=connecting url=postgres://materialize:<redacted:mzmon-url-userinfo>@mzmon-metadata-db:5432/materialize",
        ),
    },
    Fixture {
        id: "two-credentials",
        line: "level=error msg=failed url=postgres://materialize:Hunter2-not-real@mzmon-metadata-db:5432/materialize password=changeme123",
        kept: Some(
            "level=error msg=failed url=postgres://materialize:<redacted:mzmon-url-userinfo>@mzmon-metadata-db:5432/materialize password=<redacted:mzmon-password-field>",
        ),
    },
    Fixture {
        id: "loki-query-log",
        line: r#"level=info ts=2026-11-16T14:59:08.703622671Z caller=engine.go:274 component=querier org_id=loki msg="executing query" query="{job=\"loki.source.kubernetes_events\"} |= \"<redacted:\"" query_hash=2778614264 type=range length=15m0s step=1m0s"#,
        kept: None,
    },
    Fixture {
        id: "placeholder-from-upstream",
        line: "level=info msg=connecting url=postgres://materialize:<redacted:mzmon-url-userinfo>@mzmon-metadata-db:5432/materialize",
        kept: None,
    },
    Fixture {
        id: "card-placeholder",
        line: "level=error msg=declined card=<redacted:luhn>",
        kept: None,
    },
    Fixture {
        id: "plain",
        line: "level=info msg=\"reconciled 3 clusters\"",
        kept: None,
    },
];

/// Each fixture's line as the echo printed it, by id.
fn echoed(alloy: &Alloy) -> BTreeMap<String, String> {
    let mut out = BTreeMap::new();
    for line in alloy.log_text().lines() {
        let fields = logfmt_fields(line);
        if fields.get("component_id").map(String::as_str) != Some("loki.echo.out") {
            continue;
        }
        let labels = label_set(fields.get("labels").map_or("", String::as_str));
        if let Some(id) = labels.get("fixture") {
            out.insert(id.clone(), fields.get("entry").cloned().unwrap_or_default());
        }
    }
    out
}

#[test]
fn the_shadow_branch_keeps_only_its_own_redactions() {
    if !alloy_available() {
        return;
    }
    let rules = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("../alloy-pipelines/secretfilter/ingest.toml");
    let config = format!(
        r#"loki.source.api "in" {{
    http {{
        listen_address = "127.0.0.1"
        listen_port = LOKI_PORT
    }}
    forward_to = [loki.secretfilter.shadow.receiver]
}}

loki.echo "out" {{}}

{}
{}"#,
        gateway_block(
            "loki.secretfilter",
            "shadow",
            vec![(
                "gitleaks_config",
                AttributeValue::String(rules.display().to_string()),
            )],
        ),
        gateway_block(
            "loki.process",
            "secretfilterShadow",
            vec![("forward_to", refs(&["loki.echo.out.receiver"]))],
        ),
    );
    let (alloy, loki_port) = Alloy::start(&config);

    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let streams: Vec<_> = FIXTURES
        .iter()
        .enumerate()
        .map(|(i, f)| {
            serde_json::json!({
                "stream": {"fixture": f.id, "namespace": "fixtures"},
                "values": [[(now + i as u128).to_string(), f.line]],
            })
        })
        .collect();
    let body = serde_json::json!({ "streams": streams }).to_string();
    let (status, response) =
        http(loki_port, "POST", "/loki/api/v1/push", &body).expect("push the fixtures");
    assert_eq!(status, 204, "push refused: {response}");

    // Done once the filter has scanned every fixture and every copy it should
    // keep is out; then a pause, for any it shouldn't.
    let keeps = FIXTURES.iter().filter(|f| f.kept.is_some()).count();
    let deadline = Instant::now() + Duration::from_secs(30);
    let out = loop {
        let scanned = counter(
            &alloy,
            "loki_secretfilter_processing_duration_seconds_count",
            "loki.secretfilter.shadow",
        );
        let out = echoed(&alloy);
        if scanned >= FIXTURES.len() as f64 && out.len() >= keeps {
            std::thread::sleep(Duration::from_millis(500));
            break echoed(&alloy);
        }
        assert!(
            Instant::now() < deadline,
            "the filter scanned {scanned} of {} fixtures, and {} copies came out:\n{}",
            FIXTURES.len(),
            out.len(),
            alloy.log_text()
        );
        std::thread::sleep(Duration::from_millis(250));
    };

    let mut failures = Vec::new();
    for f in FIXTURES {
        let got = out.get(f.id).map(String::as_str);
        if got != f.kept {
            failures.push(format!(
                "{}:\n    want {:?}\n    got  {got:?}",
                f.id, f.kept
            ));
        }
    }
    assert!(failures.is_empty(), "{}", failures.join("\n"));
}
