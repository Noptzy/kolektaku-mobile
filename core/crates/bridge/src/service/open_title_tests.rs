use std::sync::Arc;

use application::testing::FakeCatalog;
use domain::library::{LibraryRepository, ProgressInput};
use domain::media::MediaKind;

use super::service_support::{Folder, catalog_ref, state};
use super::{detail, play};
use crate::dto::media::{MediaKindDto, MediaRefDto};

#[tokio::test]
async fn detail_and_units_follow_the_resolved_source() {
    let folder = Folder::new();
    let state = state(&folder).await;
    let view = detail::media_detail(&state, MediaKindDto::Anime, &catalog_ref())
        .await
        .unwrap()
        .catalog
        .expect("expected the catalog view");
    let (shown, sources, resolve_error) = (view.detail, view.sources, view.resolve_error);
    assert_eq!(shown.summary.title_romaji, "Spy x Family");
    assert_eq!(sources.len(), 1);
    assert_eq!(
        (sources[0].source.as_str(), sources[0].source_name.as_str()),
        ("a", "a")
    );
    assert!(resolve_error.is_none());
    let units = detail::units(&state, &catalog_ref(), None).await.unwrap();
    assert_eq!(units.source, "a");
    assert_eq!(units.units.len(), 2);
}

#[tokio::test]
async fn a_site_only_reference_opens_with_limited_data() {
    let folder = Folder::new();
    let mut state = state(&folder).await;
    state.catalog = Arc::new(FakeCatalog::new());
    let target = MediaRefDto::site("a", "a-spy");
    let view = detail::media_detail(&state, MediaKindDto::Anime, &target)
        .await
        .unwrap();
    assert!(view.site.is_some() && view.catalog.is_none());
}

#[tokio::test]
async fn a_site_page_the_catalog_knows_opens_whole_and_brings_its_history() {
    let folder = Folder::new();
    let state = state(&folder).await;
    let target = MediaRefDto::site("a", "a-spy");
    let watched = ProgressInput {
        media: target.to_domain().unwrap(),
        kind: MediaKind::Anime,
        unit_number: 3.0,
        title: "spy".into(),
        cover_url: None,
        position: 60.0,
        length: 1440.0,
        updated_at_secs: 7,
    };
    state.library.save_progress(watched).await.unwrap();
    let view = detail::media_detail(&state, MediaKindDto::Anime, &target)
        .await
        .unwrap();
    let catalog = view.catalog.expect("expected the catalog view");
    assert!(view.site.is_none() && catalog.matching);
    let history = state.library.history(MediaKind::Anime).await.unwrap();
    assert_eq!(history.len(), 1);
    assert_eq!(history[0].entry.media, catalog_ref().to_domain().unwrap());
    assert_eq!(history[0].entry.updated_at_secs, 7);
}

#[tokio::test]
async fn a_catalog_episode_opens_quickly_without_any_matched_source() {
    let folder = Folder::new();
    let state = state(&folder).await;
    let page = play::open_quick_episode(&state, &catalog_ref(), 3.0, false).unwrap();
    assert!(page.html.contains("<iframe") && !page.allowed_hosts.is_empty());
    assert!(play::open_quick_episode(&state, &catalog_ref(), 3.5, false).is_err());
}

#[tokio::test]
async fn a_glance_says_that_the_sources_are_still_being_matched() {
    let folder = Folder::new();
    let state = state(&folder).await;
    let kind = MediaKindDto::Anime;
    let glance = detail::glance(&state, kind, &catalog_ref()).await.unwrap();
    let glance = glance.unwrap().catalog.unwrap();
    assert!(glance.matching && glance.sources.is_empty());
    let whole = detail::media_detail(&state, kind, &catalog_ref()).await;
    assert!(!whole.unwrap().catalog.unwrap().matching);
}
