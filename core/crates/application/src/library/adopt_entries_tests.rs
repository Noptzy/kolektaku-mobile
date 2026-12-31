use std::sync::Arc;

use domain::library::{FavoriteInput, LibraryRepository, ProgressInput, UnitOrder};
use domain::media::{MediaId, MediaKind, MediaRef, MediaSummary, MediaTitle};
use domain::source::{ItemId, SourceId};

use super::AdoptEntries;
use crate::testing::MemoryLibrary;

const KIND: MediaKind = MediaKind::Anime;

fn site() -> MediaRef {
    MediaRef::source(SourceId::new("a"), ItemId::new("ghoul"))
}

fn known() -> MediaRef {
    MediaRef::catalog(MediaId::new(20605).unwrap())
}

fn title() -> MediaSummary {
    let id = MediaId::new(20605).unwrap();
    let mut title = MediaSummary::new(id, KIND, MediaTitle::new("Tokyo Ghoul"));
    title.year = Some(2014);
    title
}

fn watched(media: MediaRef, unit: f64, position: f64, at: u64) -> ProgressInput {
    ProgressInput {
        media,
        kind: KIND,
        unit_number: unit,
        title: "tokyo ghoul sub".into(),
        cover_url: Some("https://a.test/cover.jpg".into()),
        position,
        length: 1440.0,
        updated_at_secs: at,
    }
}

async fn library_with(entries: Vec<ProgressInput>) -> Arc<MemoryLibrary> {
    let library = Arc::new(MemoryLibrary::new());
    for entry in entries {
        library.save_progress(entry).await.unwrap();
    }
    library
}

async fn adopt(library: &Arc<MemoryLibrary>) -> usize {
    AdoptEntries::new(library.clone())
        .execute(KIND, &site(), &title())
        .await
        .unwrap()
}

#[tokio::test]
async fn history_of_the_site_page_follows_the_title_with_its_times() {
    let entries = vec![
        watched(site(), 1.0, 1400.0, 5),
        watched(site(), 2.0, 90.0, 9),
    ];
    let library = library_with(entries).await;
    assert_eq!(adopt(&library).await, 2);
    let last = library
        .last_progress(KIND, &known())
        .await
        .unwrap()
        .unwrap();
    assert_eq!((last.entry.unit_number, last.entry.position), (2.0, 90.0));
    assert_eq!(last.entry.updated_at_secs, 9);
    assert_eq!(last.entry.title, "Tokyo Ghoul");
    assert_eq!(
        last.entry.cover_url.as_deref(),
        Some("https://a.test/cover.jpg")
    );
    assert_eq!(library.history(KIND).await.unwrap().len(), 2);
    assert_eq!(adopt(&library).await, 0);
}

#[tokio::test]
async fn the_newest_progress_of_an_episode_wins() {
    let entries = vec![
        watched(known(), 1.0, 700.0, 20),
        watched(site(), 1.0, 100.0, 10),
        watched(known(), 2.0, 50.0, 1),
        watched(site(), 2.0, 800.0, 30),
    ];
    let library = library_with(entries).await;
    adopt(&library).await;
    for (unit, position) in [(1.0, 700.0), (2.0, 800.0)] {
        let found = library.progress_for(KIND, &known(), unit).await.unwrap();
        assert_eq!(found.unwrap().entry.position, position);
    }
    assert_eq!(library.history(KIND).await.unwrap().len(), 2);
}

#[tokio::test]
async fn a_saved_title_and_its_order_come_along_once() {
    let library = library_with(Vec::new()).await;
    let saved = FavoriteInput {
        media: site(),
        kind: KIND,
        title: "tokyo ghoul sub".into(),
        cover_url: None,
        score: Some(7.8),
        year: None,
        format: Some("TV".into()),
    };
    library.toggle_favorite(saved).await.unwrap();
    library
        .set_unit_order(KIND, &site(), UnitOrder::Desc)
        .await
        .unwrap();
    assert_eq!(adopt(&library).await, 1);
    let favorites = library.favorites(KIND).await.unwrap();
    assert_eq!(favorites.len(), 1);
    let entry = &favorites[0].entry;
    assert_eq!((&entry.media, entry.year), (&known(), Some(2014)));
    assert_eq!(
        (entry.score, entry.format.as_deref()),
        (Some(7.8), Some("TV"))
    );
    let order = library.unit_order(KIND, &known()).await.unwrap();
    assert_eq!(order, UnitOrder::Desc);
}

#[tokio::test]
async fn other_titles_are_left_alone() {
    let other = MediaRef::source(SourceId::new("a"), ItemId::new("other"));
    let library = library_with(vec![watched(other.clone(), 1.0, 5.0, 1)]).await;
    assert_eq!(adopt(&library).await, 0);
    let kept = library.last_progress(KIND, &other).await.unwrap();
    assert!(kept.is_some());
}
