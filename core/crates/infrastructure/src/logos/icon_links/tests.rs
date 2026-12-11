use super::*;

const PAGE: &str = "https://site.test/home/";

fn html(links: &str) -> String {
    format!("<html><head>{links}</head><body></body></html>")
}

#[test]
fn icons_and_the_manifest_are_read_with_absolute_addresses() {
    let page = html(
        r#"<link rel="icon" href="/fav-32.png" sizes="32x32">
           <link rel="apple-touch-icon" href="touch.png">
           <link rel="manifest" href="/site.webmanifest">
           <link rel="stylesheet" href="/app.css">"#,
    );
    let found = page_icons(&page, PAGE);
    assert_eq!(
        found.manifest.as_deref(),
        Some("https://site.test/site.webmanifest")
    );
    assert_eq!(
        found.icons,
        vec![
            IconCandidate {
                url: "https://site.test/fav-32.png".into(),
                size: 32
            },
            IconCandidate {
                url: "https://site.test/home/touch.png".into(),
                size: 180
            },
        ]
    );
}

#[test]
fn shortcut_icons_count_as_icons() {
    let page = html(r#"<link rel="shortcut icon" href="/favicon.png" sizes="16x16 64x64">"#);
    assert_eq!(page_icons(&page, PAGE).icons[0].size, 64);
}

#[test]
fn manifest_icons_are_resolved_against_the_manifest() {
    let json = r#"{"icons":[{"src":"icons/192.png","sizes":"192x192"},{"src":"/512.png","sizes":"512x512"}]}"#;
    let icons = manifest_icons(json, "https://site.test/assets/site.webmanifest");
    assert_eq!(icons[0].url, "https://site.test/assets/icons/192.png");
    assert_eq!(icons[1].size, 512);
}

#[test]
fn a_broken_manifest_gives_nothing() {
    assert!(manifest_icons("not json", "https://site.test/m.json").is_empty());
}

#[test]
fn the_smallest_sharp_icon_wins() {
    let icons = vec![
        IconCandidate {
            url: "a".into(),
            size: 32,
        },
        IconCandidate {
            url: "b".into(),
            size: 512,
        },
        IconCandidate {
            url: "c".into(),
            size: 96,
        },
    ];
    assert_eq!(best_icon(&icons).unwrap().url, "c");
}

#[test]
fn without_a_sharp_icon_the_largest_one_is_used() {
    let icons = vec![
        IconCandidate {
            url: "a".into(),
            size: 16,
        },
        IconCandidate {
            url: "b".into(),
            size: 32,
        },
    ];
    assert_eq!(best_icon(&icons).unwrap().url, "b");
    assert!(best_icon(&[]).is_none());
}

#[test]
fn the_favicon_sits_at_the_site_root() {
    assert_eq!(
        favicon_of(PAGE).as_deref(),
        Some("https://site.test/favicon.ico")
    );
}
