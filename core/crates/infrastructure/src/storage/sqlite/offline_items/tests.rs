use application::streaming::Cue;
use domain::media::{MediaId, MediaKind, MediaRef};

use super::{LARGEST_COVER_BYTES, OfflineTitle, SqliteOfflineItems, StoredSubtitle};
use crate::storage::Database;

fn items() -> SqliteOfflineItems {
    SqliteOfflineItems::new(Database::in_memory().unwrap())
}

fn track(name: &str, default: bool) -> StoredSubtitle {
    StoredSubtitle {
        name: name.into(),
        language: Some("id".into()),
        default,
        cues: vec![Cue {
            start_ms: 1_000,
            end_ms: 2_000,
            text: "Halo".into(),
        }],
    }
}

fn info(title: &str) -> OfflineTitle {
    OfflineTitle {
        title: title.into(),
        synopsis: Some("Ringkas".into()),
        episodes: Some(12),
    }
}

#[tokio::test]
async fn the_cues_of_a_download_are_kept_and_forgotten() {
    let items = items();
    assert_eq!(items.subtitles(7).await.unwrap(), None);
    let tracks = vec![track("Indonesia", true), track("Inggris", false)];
    items.save_subtitles(7, tracks.clone()).await.unwrap();
    assert_eq!(items.subtitles(7).await.unwrap(), Some(tracks));
    items.forget_subtitles(7).await.unwrap();
    assert_eq!(items.subtitles(7).await.unwrap(), None);
}

#[tokio::test]
async fn a_title_keeps_its_cover_when_saved_again_without_one() {
    let items = items();
    let media = MediaRef::catalog(MediaId::new(21).unwrap());
    items
        .save_title(MediaKind::Anime, &media, info("Satu"), Some(vec![1, 2, 3]))
        .await
        .unwrap();
    items
        .save_title(MediaKind::Anime, &media, info("Dua"), None)
        .await
        .unwrap();
    let (stored, cover) = items
        .title(MediaKind::Anime, &media)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(stored.title, "Dua");
    assert_eq!(cover, Some(vec![1, 2, 3]));
    assert!(
        items
            .title(MediaKind::Manga, &media)
            .await
            .unwrap()
            .is_none()
    );
}

#[tokio::test]
async fn a_cover_that_is_too_big_is_not_stored() {
    let items = items();
    let media = MediaRef::catalog(MediaId::new(5).unwrap());
    let big = vec![0u8; LARGEST_COVER_BYTES + 1];
    items
        .save_title(MediaKind::Anime, &media, info("Besar"), Some(big))
        .await
        .unwrap();
    let (_, cover) = items
        .title(MediaKind::Anime, &media)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(cover, None);
}
