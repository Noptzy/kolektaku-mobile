use std::sync::Arc;

use domain::error::SourceError;

use super::{DEFAULTS, MalClient};
use crate::config::{CatalogKeys, CatalogService};
use crate::fixtures;
use crate::http::{FakeHttp, HttpResponse};

fn client(response: HttpResponse) -> (MalClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::always(response));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Mal, Some("kunci-uji"));
    (
        MalClient::new(http.clone(), keys, DEFAULTS.settings()),
        http,
    )
}

async fn failure(response: HttpResponse) -> SourceError {
    client(response).0.anime(1).await.unwrap_err()
}

#[tokio::test]
async fn an_anime_is_asked_with_the_client_id_header() {
    let (client, http) = client(HttpResponse::new(200, fixtures::mal_api("anime.json")));
    assert_eq!(client.anime(30_230).await.unwrap().score, Some(8.42));
    let request = &http.requests()[0];
    assert!(
        request
            .url
            .starts_with("https://api.myanimelist.net/v2/anime/30230?fields=id,")
    );
    assert_eq!(request.header("X-MAL-CLIENT-ID"), Some("kunci-uji"));
    assert!(!request.url.contains("kunci-uji"));
}

#[tokio::test]
async fn failures_are_told_apart() {
    let forbidden = failure(HttpResponse::new(403, fixtures::mal_api("forbidden.json"))).await;
    assert!(matches!(forbidden, SourceError::Unsupported(_)));
    let missing = failure(HttpResponse::new(404, "{}")).await;
    assert!(matches!(missing, SourceError::NotFound(_)));
    let down = failure(HttpResponse::new(502, "")).await;
    assert!(matches!(down, SourceError::Unavailable(_)));
    let broken = failure(HttpResponse::new(200, "<html>")).await;
    assert!(matches!(broken, SourceError::MarkupChanged(_)));
    let changed = failure(HttpResponse::new(200, r#"{"data":[]}"#)).await;
    assert!(matches!(changed, SourceError::MarkupChanged(_)));
    let limited = failure(HttpResponse::new(429, "").with_header("retry-after", "3")).await;
    assert_eq!(
        limited,
        SourceError::RateLimited {
            retry_after_secs: Some(3)
        }
    );
}

#[tokio::test]
async fn without_a_key_or_when_switched_off_nothing_is_asked() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
    let keys = Arc::new(CatalogKeys::default());
    let bare = MalClient::new(http.clone(), keys.clone(), DEFAULTS.settings());
    assert!(!bare.is_on());
    assert_eq!(
        bare.anime(1).await,
        Err(SourceError::Unsupported(
            "kunci MyAnimeList belum diisi".into()
        ))
    );
    keys.set(CatalogService::Mal, Some("kunci-uji"));
    let mut settings = DEFAULTS.settings();
    settings.enabled = false;
    let off = MalClient::new(http.clone(), keys, settings);
    assert!(off.anime(1).await.is_err());
    assert!(http.requests().is_empty());
}

#[tokio::test]
async fn a_key_is_checked_against_a_known_anime() {
    let (good, http) = client(HttpResponse::new(200, r#"{"id":1}"#));
    assert_eq!(good.check_key("calon").await, Ok(()));
    assert_eq!(http.requests()[0].header("x-mal-client-id"), Some("calon"));
    let (bad, _) = client(HttpResponse::new(403, fixtures::mal_api("forbidden.json")));
    assert!(bad.check_key("calon").await.is_err());
}
