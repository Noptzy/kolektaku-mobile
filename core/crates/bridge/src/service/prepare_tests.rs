use application::testing::FakeCatalog;
use domain::library::{FavoriteInput, LibraryRepository};
use domain::media::{
    MediaDetail, MediaId, MediaKind, MediaListKind, MediaRef, MediaSummary, MediaTitle,
};

use super::detail_stored::stored_detail;
use super::prepare::prepare_ahead;
use super::service_support::{Folder, state_with_catalog};
use crate::dto::media::{MediaKindDto, MediaRefDto};

fn summary(id: u64, title: &str) -> MediaSummary {
    MediaSummary::new(
        MediaId::new(id).unwrap(),
        MediaKind::Anime,
        MediaTitle::new(title),
    )
}

fn catalog() -> FakeCatalog {
    FakeCatalog::new()
        .with_detail(MediaDetail::new(summary(7, "Favorit")))
        .with_list(
            MediaKind::Anime,
            MediaListKind::Trending,
            vec![summary(7, "Favorit")],
        )
}

async fn favorite(state: &crate::state::AppState<FakeCatalog>) {
    let input = FavoriteInput {
        media: MediaRef::catalog(MediaId::new(7).unwrap()),
        kind: MediaKind::Anime,
        title: "Favorit".into(),
        cover_url: None,
        score: None,
        year: None,
        format: None,
    };
    state.library.toggle_favorite(input).await.unwrap();
}

#[tokio::test]
async fn a_favorite_detail_is_ready_before_it_is_opened() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, catalog()).await;
    favorite(&state).await;
    let summary = prepare_ahead(&state, 600).await;
    assert!(summary.details >= 1);
    assert!(summary.home_parts >= 1);
    assert!(!summary.stopped_early);
    let stored = stored_detail(&state, MediaKindDto::Anime, &MediaRefDto::catalog(7)).await;
    assert!(stored.is_some());
}

#[tokio::test]
async fn no_time_left_means_nothing_is_asked() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, catalog()).await;
    favorite(&state).await;
    let summary = prepare_ahead(&state, 0).await;
    assert!(summary.stopped_early);
    assert_eq!((summary.home_parts, summary.details), (0, 0));
}
