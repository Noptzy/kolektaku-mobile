use application::testing::FakeCatalog;
use domain::download::DownloadTarget;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaRef, MediaSummary, MediaTitle};

use super::detail::media_detail;
use super::offline_title::{info_from, remember_title, stored_title};
use super::service_support::{Folder, state_with_catalog};
use crate::dto::media::{MediaKindDto, MediaRefDto};

fn frieren() -> MediaDetail {
    let mut summary = MediaSummary::new(
        MediaId::new(154_587).unwrap(),
        MediaKind::Anime,
        MediaTitle::new("Sousou no Frieren"),
    );
    summary.unit_count = Some(28);
    let mut detail = MediaDetail::new(summary);
    detail.description = "Seorang  penyihir\nelf berjalan lagi. ".repeat(40);
    detail
}

fn target() -> DownloadTarget {
    DownloadTarget {
        media: MediaRef::catalog(MediaId::new(154_587).unwrap()),
        kind: MediaKind::Anime,
        title: "Frieren".into(),
        episode: 3.0,
        cover_url: None,
    }
}

#[test]
fn without_a_stored_detail_only_the_title_is_known() {
    let info = info_from(None, "Frieren");
    assert_eq!(
        (info.title.as_str(), info.synopsis, info.episodes),
        ("Frieren", None, None)
    );
}

#[tokio::test]
async fn an_opened_detail_gives_a_short_synopsis_and_the_episode_count() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new().with_detail(frieren())).await;
    media_detail(&state, MediaKindDto::Anime, &MediaRefDto::catalog(154_587))
        .await
        .unwrap();
    remember_title(&state, &target()).await;
    let (info, cover) = state
        .offline_items
        .title(MediaKind::Anime, &target().media)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(info.episodes, Some(28));
    let synopsis = info.synopsis.unwrap();
    assert!(synopsis.starts_with("Seorang penyihir elf"));
    assert!(synopsis.ends_with('…'));
    assert!(synopsis.chars().count() <= 401);
    assert_eq!(cover, None);
}

#[tokio::test]
async fn a_remembered_title_is_served_back_with_its_cover() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    let reference = MediaRefDto::catalog(154_587);
    assert!(
        stored_title(&state, MediaKindDto::Anime, &reference)
            .await
            .is_none()
    );
    let info = info_from(None, "Frieren");
    state
        .offline_items
        .save_title(MediaKind::Anime, &target().media, info, Some(vec![9, 9]))
        .await
        .unwrap();
    let stored = stored_title(&state, MediaKindDto::Anime, &reference)
        .await
        .unwrap();
    assert_eq!(
        (stored.title.as_str(), stored.cover),
        ("Frieren", Some(vec![9, 9]))
    );
}
