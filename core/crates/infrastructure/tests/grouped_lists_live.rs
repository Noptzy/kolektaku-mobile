use std::sync::Arc;

use application::ports::{Clock, MetadataCatalog};
use domain::media::{MediaKind, MediaListKind};
use infrastructure::catalog::anilist::AniListCatalog;
use infrastructure::clock::SystemClock;
use infrastructure::http::{HttpClient, ReqwestClient};

fn catalog() -> AniListCatalog {
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::standard().unwrap());
    let clock: Arc<dyn Clock> = Arc::new(SystemClock);
    AniListCatalog::new(http, clock)
}

async fn check(kind: MediaKind, lists: &[MediaListKind]) {
    let pages = catalog().lists(kind, lists).await.unwrap();
    assert_eq!(pages.len(), lists.len());
    for (list, page) in lists.iter().zip(&pages) {
        println!("{kind:?} {list:?}: {} titles", page.items.len());
    }
    assert!(pages.iter().any(|page| !page.items.is_empty()));
}

#[tokio::test]
#[ignore]
async fn the_anime_screen_top_group_is_accepted_by_the_catalog() {
    check(
        MediaKind::Anime,
        &[
            MediaListKind::Trending,
            MediaListKind::TopRated,
            MediaListKind::NewThisWeek,
            MediaListKind::FinishedThisWeek,
            MediaListKind::Returning,
        ],
    )
    .await;
}

#[tokio::test]
#[ignore]
async fn the_anime_rest_group_is_accepted_by_the_catalog() {
    check(
        MediaKind::Anime,
        &[MediaListKind::Seasonal, MediaListKind::Popular],
    )
    .await;
}

#[tokio::test]
#[ignore]
async fn the_comic_top_group_is_accepted_by_the_catalog() {
    check(
        MediaKind::Manga,
        &[
            MediaListKind::Trending,
            MediaListKind::TopRated,
            MediaListKind::NewThisWeek,
            MediaListKind::FinishedThisWeek,
        ],
    )
    .await;
}

#[tokio::test]
#[ignore]
async fn a_grouped_list_matches_the_same_list_asked_alone() {
    let catalog = catalog();
    for list in [MediaListKind::Returning, MediaListKind::TopRated] {
        let alone = catalog.list(MediaKind::Anime, list, 1).await.unwrap();
        let grouped = catalog.lists(MediaKind::Anime, &[list]).await.unwrap();
        let ids = |items: &[domain::media::MediaSummary]| {
            items.iter().map(|item| item.id).collect::<Vec<_>>()
        };
        println!(
            "{list:?}: alone {} grouped {}",
            alone.items.len(),
            grouped[0].items.len()
        );
        assert_eq!(ids(&alone.items), ids(&grouped[0].items));
    }
}
