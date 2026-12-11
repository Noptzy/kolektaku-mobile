use application::catalog::{HomePart, HomeSection, HomeSectionId, MediaCard};
use application::ports::{HomeSnapshots, StoredHome};
use domain::media::{MediaId, MediaKind, MediaSummary, MediaTitle};
use rusqlite::params;

use super::SqliteHomeSnapshots;
use crate::storage::Database;

fn store() -> (SqliteHomeSnapshots, Database) {
    let database = Database::in_memory().unwrap();
    (SqliteHomeSnapshots::new(database.clone()), database)
}

fn section(title: &str) -> HomeSection {
    let summary = MediaSummary::new(
        MediaId::new(7).unwrap(),
        MediaKind::Anime,
        MediaTitle::new(title),
    );
    HomeSection {
        id: HomeSectionId::Trending,
        cards: vec![MediaCard::of_media(summary)],
    }
}

fn stored(title: &str, at: u64) -> StoredHome {
    StoredHome {
        sections: vec![section(title)],
        fetched_at_secs: at,
    }
}

#[tokio::test]
async fn nothing_is_stored_at_first() {
    let (store, _) = store();
    let found = store.read(MediaKind::Anime, HomePart::Top).await.unwrap();
    assert_eq!(found, None);
}

#[tokio::test]
async fn a_written_part_reads_back_whole() {
    let (store, _) = store();
    store
        .write(MediaKind::Anime, HomePart::Top, stored("Alpha", 100))
        .await
        .unwrap();
    let found = store.read(MediaKind::Anime, HomePart::Top).await.unwrap();
    assert_eq!(found, Some(stored("Alpha", 100)));
}

#[tokio::test]
async fn writing_again_replaces_the_old_part() {
    let (store, _) = store();
    store
        .write(MediaKind::Anime, HomePart::Top, stored("Alpha", 100))
        .await
        .unwrap();
    store
        .write(MediaKind::Anime, HomePart::Top, stored("Beta", 200))
        .await
        .unwrap();
    let found = store
        .read(MediaKind::Anime, HomePart::Top)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(found, stored("Beta", 200));
}

#[tokio::test]
async fn kinds_and_parts_are_kept_apart() {
    let (store, _) = store();
    store
        .write(MediaKind::Anime, HomePart::Top, stored("Alpha", 100))
        .await
        .unwrap();
    assert_eq!(
        store.read(MediaKind::Manga, HomePart::Top).await.unwrap(),
        None
    );
    assert_eq!(
        store.read(MediaKind::Anime, HomePart::Rest).await.unwrap(),
        None
    );
}

#[tokio::test]
async fn a_damaged_snapshot_reads_as_missing() {
    let (store, database) = store();
    database
        .run(|connection| {
            connection.execute(
                "INSERT INTO home_snapshot(kind, part, payload, fetched_at) VALUES (?1, ?2, ?3, ?4)",
                params!["anime", "top", "{not json", 5],
            )
        })
        .await
        .unwrap();
    assert_eq!(
        store.read(MediaKind::Anime, HomePart::Top).await.unwrap(),
        None
    );
}
