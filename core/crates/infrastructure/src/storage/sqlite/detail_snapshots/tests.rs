use application::detail::{CatalogView, MediaView, UnitsView};
use application::ports::{DetailSnapshots, StoredView};
use application::sources::ResolvedSources;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaRef, MediaSummary, MediaTitle};
use domain::source::{ItemId, SourceId, Unit};

use super::SqliteDetailSnapshots;
use crate::storage::Database;

fn store() -> SqliteDetailSnapshots {
    SqliteDetailSnapshots::new(Database::in_memory().unwrap())
}

fn frieren() -> MediaRef {
    MediaRef::catalog(MediaId::new(154_587).unwrap())
}

fn view(title: &str) -> StoredView {
    let summary = MediaSummary::new(
        MediaId::new(154_587).unwrap(),
        MediaKind::Anime,
        MediaTitle::new(title),
    );
    StoredView {
        view: MediaView::Catalog(Box::new(CatalogView {
            detail: MediaDetail::new(summary),
            sources: ResolvedSources { links: Vec::new() },
            resolve_error: None,
        })),
        fetched_at_secs: 500,
    }
}

fn units(count: u32) -> UnitsView {
    UnitsView {
        source: SourceId::new("a"),
        item: ItemId::new("1/frieren"),
        units: (1..=count)
            .map(|number| {
                Unit::new(
                    format!("e{number}"),
                    f64::from(number),
                    format!("Episode {number}"),
                )
            })
            .collect(),
    }
}

#[tokio::test]
async fn a_detail_reads_back_whole() {
    let store = store();
    store
        .write_view(MediaKind::Anime, &frieren(), view("Frieren"))
        .await
        .unwrap();
    let found = store.read_view(MediaKind::Anime, &frieren()).await.unwrap();
    assert_eq!(found, Some(view("Frieren")));
}

#[tokio::test]
async fn kinds_keep_their_own_detail() {
    let store = store();
    store
        .write_view(MediaKind::Anime, &frieren(), view("Frieren"))
        .await
        .unwrap();
    assert_eq!(
        store.read_view(MediaKind::Manga, &frieren()).await.unwrap(),
        None
    );
}

#[tokio::test]
async fn the_newest_episode_list_replaces_the_old_one() {
    let store = store();
    store.write_units(&frieren(), units(9)).await.unwrap();
    store.write_units(&frieren(), units(10)).await.unwrap();
    let found = store.read_units(&frieren()).await.unwrap().unwrap();
    assert_eq!(found.units.len(), 10);
}

#[tokio::test]
async fn nothing_stored_reads_as_missing() {
    let store = store();
    assert_eq!(store.read_units(&frieren()).await.unwrap(), None);
    assert_eq!(
        store.read_view(MediaKind::Anime, &frieren()).await.unwrap(),
        None
    );
}

#[tokio::test]
async fn views_fetched_too_long_ago_are_forgotten() {
    let store = store();
    let media = frieren();
    store
        .write_view(MediaKind::Anime, &media, view("Frieren"))
        .await
        .unwrap();
    assert_eq!(store.forget_before(500).await, Ok(0));
    assert_eq!(store.forget_before(501).await, Ok(1));
    let left = store.read_view(MediaKind::Anime, &media).await.unwrap();
    assert!(left.is_none());
}
