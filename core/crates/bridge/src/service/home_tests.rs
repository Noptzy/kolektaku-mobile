use std::sync::Arc;

use application::testing::FakeCatalog;
use domain::media::{MediaId, MediaKind, MediaListKind, MediaSummary, MediaTitle};

use super::home;
use super::service_support::{Folder, state_with_catalog};
use crate::dto::home::HomePartDto;
use crate::dto::media::MediaKindDto;

fn titled(id: u64, title: &str) -> MediaSummary {
    MediaSummary::new(
        MediaId::new(id).unwrap(),
        MediaKind::Anime,
        MediaTitle::new(title),
    )
}

fn catalog_with_trending(title: &str) -> FakeCatalog {
    FakeCatalog::new().with_list(
        MediaKind::Anime,
        MediaListKind::Trending,
        vec![titled(1, title)],
    )
}

fn first_title(outcome: &crate::dto::home::HomePartOutcomeDto) -> String {
    outcome.sections[0].cards[0].title.clone()
}

#[tokio::test]
async fn nothing_is_stored_before_the_first_refresh() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, catalog_with_trending("Alpha")).await;
    assert!(
        home::stored(&state, MediaKindDto::Anime, HomePartDto::Top)
            .await
            .is_none()
    );
}

#[tokio::test]
async fn a_refreshed_part_is_stored_for_the_next_launch() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, catalog_with_trending("Alpha")).await;
    let fetched = home::refresh(&state, MediaKindDto::Anime, HomePartDto::Top, false)
        .await
        .unwrap();
    assert_eq!(first_title(&fetched), "Alpha");
    let stored = home::stored(&state, MediaKindDto::Anime, HomePartDto::Top)
        .await
        .unwrap();
    assert_eq!(first_title(&stored), "Alpha");
    assert!(stored.fresh);
}

#[tokio::test]
async fn forcing_asks_the_fresh_catalog_and_keeps_its_answer() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, catalog_with_trending("Alpha"))
        .await
        .with_fresh_catalog(Arc::new(catalog_with_trending("Beta")));
    home::refresh(&state, MediaKindDto::Anime, HomePartDto::Top, false)
        .await
        .unwrap();
    let forced = home::refresh(&state, MediaKindDto::Anime, HomePartDto::Top, true)
        .await
        .unwrap();
    assert_eq!(first_title(&forced), "Beta");
    let stored = home::stored(&state, MediaKindDto::Anime, HomePartDto::Top)
        .await
        .unwrap();
    assert_eq!(first_title(&stored), "Beta");
}

#[tokio::test]
async fn two_screens_asking_at_once_share_one_catalog_request() {
    let folder = Folder::new();
    let catalog = Arc::new(catalog_with_trending("Alpha"));
    let state = state_with_catalog(&folder, catalog_with_trending("unused"))
        .await
        .with_fresh_catalog(catalog.clone());
    let mut state = state;
    state.catalog = catalog.clone();
    let (one, two) = tokio::join!(
        home::refresh(&state, MediaKindDto::Anime, HomePartDto::Top, false),
        home::refresh(&state, MediaKindDto::Anime, HomePartDto::Top, false),
    );
    assert_eq!(first_title(&one.unwrap()), "Alpha");
    assert_eq!(first_title(&two.unwrap()), "Alpha");
    let trending_calls = catalog
        .calls()
        .iter()
        .filter(|call| call.contains("Trending"))
        .count();
    assert_eq!(trending_calls, 1);
}
