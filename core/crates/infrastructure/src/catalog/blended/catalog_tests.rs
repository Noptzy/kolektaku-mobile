use application::ports::MetadataCatalog;
use domain::error::SourceError;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaSummary, MediaTitle};

use super::test_support::{Rig, SHOW_DATES, healthy, ok, rig};
use crate::http::{HttpRequest, HttpResponse};

fn id() -> MediaId {
    MediaId::new(1).unwrap()
}

async fn fast(rig: &Rig) -> MediaDetail {
    let detail = rig.catalog.detail_fast(MediaKind::Anime, id()).await;
    detail.unwrap()
}

#[tokio::test]
async fn without_keys_the_app_works_exactly_as_before() {
    let rig = rig(healthy);
    let detail = fast(&rig).await;
    assert!(!detail.description.contains("Seven noble families"));
    let episodes = rig.catalog.episode_titles(&detail).await;
    assert_eq!(episodes[0].title, "Old One");
    assert_eq!(
        rig.asked("themoviedb.org") + rig.asked("api.myanimelist"),
        0
    );
}

#[tokio::test]
async fn episode_titles_and_pictures_come_from_the_new_source_first() {
    let rig = rig(healthy).with_keys();
    let detail = MediaDetail::new(MediaSummary::new(
        id(),
        MediaKind::Anime,
        MediaTitle::new("X"),
    ));
    let episodes = rig.catalog.episode_titles(&detail).await;
    assert_eq!(episodes[0].title, "Winter Is Coming");
    assert_eq!(episodes[1].title, "The Kingsroad");
    let pictures: Vec<&str> = episodes
        .iter()
        .filter_map(|episode| episode.thumbnail_url.as_deref())
        .collect();
    assert!(pictures[0].starts_with("https://image.tmdb.org/t/p/"));
    assert!(pictures[1].starts_with("https://image.tmdb.org/t/p/"));
    assert_eq!(episodes[2].title, "Old Eleven");
    assert_eq!(pictures[2], "https://old.test/11.jpg");
}

#[tokio::test]
async fn the_detail_page_gains_text_and_official_providers() {
    let rig = rig(healthy).with_keys();
    let detail = fast(&rig).await;
    assert!(detail.description.starts_with("Seven noble families"));
    assert_eq!(detail.links[0].site, "HBO Go");
}

#[tokio::test]
async fn the_anime_service_alone_still_gives_its_synopsis() {
    let rig = rig(healthy).with_keys();
    rig.access
        .keys
        .set(crate::config::CatalogService::Tmdb, None);
    let detail = fast(&rig).await;
    assert!(detail.description.starts_with("After the National"));
    assert_eq!(rig.asked("themoviedb.org"), 0);
}

#[tokio::test]
async fn a_failing_service_never_hides_the_detail_or_the_old_episodes() {
    fn struggling(request: &HttpRequest) -> HttpResponse {
        match request.url.as_str() {
            url if url.contains("themoviedb.org") => {
                HttpResponse::new(429, "").with_header("retry-after", "30")
            }
            url if url.contains("api.myanimelist") => HttpResponse::new(500, ""),
            _ => healthy(request),
        }
    }
    let rig = rig(struggling).with_keys();
    let detail = fast(&rig).await;
    assert!(!detail.description.is_empty());
    let episodes = rig.catalog.episode_titles(&detail).await;
    assert_eq!(episodes[0].title, "Old One");
}

#[tokio::test]
async fn comics_never_ask_the_new_sources() {
    let rig = rig(healthy).with_keys();
    let _ = rig.catalog.detail_fast(MediaKind::Manga, id()).await;
    assert_eq!(rig.asked("ani.zip") + rig.asked("themoviedb.org"), 0);
}

#[tokio::test]
async fn a_base_failure_is_still_a_failure() {
    fn base_down(request: &HttpRequest) -> HttpResponse {
        if request.url.contains("graphql") {
            return HttpResponse::new(503, "");
        }
        ok(SHOW_DATES)
    }
    let rig = rig(base_down).with_keys();
    let answer = rig.catalog.detail_fast(MediaKind::Anime, id()).await;
    assert!(matches!(answer, Err(SourceError::Unavailable(_))));
}
