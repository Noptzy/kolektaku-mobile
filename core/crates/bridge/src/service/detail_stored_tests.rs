use application::testing::FakeCatalog;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaSummary, MediaTitle};

use super::detail::media_detail;
use super::detail_stored::{stored_detail, stored_units};
use super::service_support::{Folder, state_with_catalog};
use crate::dto::media::{MediaKindDto, MediaRefDto};

fn frieren() -> MediaDetail {
    MediaDetail::new(MediaSummary::new(
        MediaId::new(154_587).unwrap(),
        MediaKind::Anime,
        MediaTitle::new("Sousou no Frieren"),
    ))
}

#[tokio::test]
async fn nothing_is_stored_before_the_detail_was_opened() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new().with_detail(frieren())).await;
    let reference = MediaRefDto::catalog(154_587);
    assert!(
        stored_detail(&state, MediaKindDto::Anime, &reference)
            .await
            .is_none()
    );
    assert!(stored_units(&state, &reference).await.is_none());
}

#[tokio::test]
async fn an_opened_detail_is_stored_for_the_next_time() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new().with_detail(frieren())).await;
    let reference = MediaRefDto::catalog(154_587);
    media_detail(&state, MediaKindDto::Anime, &reference)
        .await
        .unwrap();
    let stored = stored_detail(&state, MediaKindDto::Anime, &reference)
        .await
        .unwrap();
    let title = stored.catalog.unwrap().detail.summary.title_romaji;
    assert_eq!(title, "Sousou no Frieren");
}
