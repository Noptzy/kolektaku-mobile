use application::testing::FakeCatalog;
use infrastructure::config::SourceSettings;

use super::logos::source_logo;
use super::service_support::{Folder, state_with_catalog};

fn site(id: &str, logo: Option<&str>) -> SourceSettings {
    SourceSettings {
        id: id.into(),
        base_url: format!("https://{id}.test/"),
        api_url: None,
        enabled: true,
        priority: 1,
        logo: logo.map(str::to_string),
        doh: false,
    }
}

#[tokio::test]
async fn a_logo_from_the_config_wins_without_any_request() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new())
        .await
        .with_source_sites(vec![site("kura", Some("https://kura.test/logo.png"))]);
    assert_eq!(
        source_logo(&state, "kura").await.as_deref(),
        Some("https://kura.test/logo.png")
    );
}

#[tokio::test]
async fn an_unknown_source_has_no_logo() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    assert_eq!(source_logo(&state, "nobody").await, None);
}

#[tokio::test]
async fn an_unreachable_site_gives_no_logo_for_now() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new())
        .await
        .with_source_sites(vec![site("kura", None)]);
    assert_eq!(source_logo(&state, "kura").await, None);
}
