use std::sync::Arc;

use domain::error::SourceError;

use super::{DEFAULTS, TmdbClient, TmdbRef};
use crate::config::{CatalogKeys, CatalogService};
use crate::fixtures;
use crate::http::{FakeHttp, HttpResponse};

const KEY: &str = "kunci-uji";

fn client(response: HttpResponse) -> (TmdbClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::always(response));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Tmdb, Some(KEY));
    let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
    (client, http)
}

async fn title_from(response: HttpResponse) -> Result<super::TmdbTitle, SourceError> {
    client(response).0.title(TmdbRef::Show(1399)).await
}

#[tokio::test]
async fn a_title_is_asked_with_the_key_in_the_header_and_never_in_the_address() {
    let (client, http) = client(HttpResponse::new(200, fixtures::tmdb("show.json")));
    let title = client.title(TmdbRef::Show(1399)).await.unwrap();
    assert_eq!(title.providers[0].site, "HBO Go");
    let request = &http.requests()[0];
    assert_eq!(request.header("authorization"), Some("Bearer kunci-uji"));
    assert!(!request.url.contains(KEY));
}

#[tokio::test]
async fn a_season_is_read_in_indonesian_and_english() {
    let (client, http) = client(HttpResponse::new(200, fixtures::tmdb("season.json")));
    let season = client.season(1399, 1).await.unwrap();
    assert_eq!(season.episodes.len(), 10);
    let asked: Vec<String> = http.requests().into_iter().map(|one| one.url).collect();
    assert_eq!(asked.len(), 2);
    assert!(asked.iter().any(|url| url.ends_with("language=id-ID")));
    assert!(asked.iter().any(|url| url.ends_with("language=en-US")));
}

#[tokio::test]
async fn lookups_return_the_known_ids_or_nothing() {
    let (found, _) = client(HttpResponse::new(200, fixtures::tmdb("find.json")));
    assert_eq!(
        found.find_by_imdb("tt17663992").await.unwrap().movies,
        vec![934_433]
    );
    let empty = r#"{"movie_results":[],"tv_results":[]}"#;
    let (nothing, _) = client(HttpResponse::new(200, empty));
    let found = nothing.find_by_tvdb(1).await.unwrap();
    assert!(found.movies.is_empty() && found.shows.is_empty());
}

#[tokio::test]
async fn failures_are_told_apart() {
    let rejected = title_from(HttpResponse::new(401, fixtures::tmdb("rejected.json"))).await;
    assert!(matches!(rejected, Err(SourceError::Unsupported(_))));
    let missing = title_from(HttpResponse::new(404, "{}")).await;
    assert!(matches!(missing, Err(SourceError::NotFound(_))));
    let down = title_from(HttpResponse::new(503, "busy")).await;
    assert!(matches!(down, Err(SourceError::Unavailable(_))));
    let broken = title_from(HttpResponse::new(200, "{\"id\":")).await;
    assert!(matches!(broken, Err(SourceError::MarkupChanged(_))));
    let changed = title_from(HttpResponse::new(200, r#"{"items":[]}"#)).await;
    assert!(matches!(changed, Err(SourceError::MarkupChanged(_))));
}

#[tokio::test]
async fn a_rate_limit_carries_the_wait() {
    let limited = HttpResponse::new(429, "").with_header("Retry-After", "11");
    assert_eq!(
        title_from(limited).await,
        Err(SourceError::RateLimited {
            retry_after_secs: Some(11)
        })
    );
}

#[tokio::test]
async fn without_a_key_or_when_switched_off_nothing_is_asked() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
    let keys = Arc::new(CatalogKeys::default());
    let bare = TmdbClient::new(http.clone(), keys.clone(), DEFAULTS.settings());
    assert!(!bare.is_on());
    let refused = bare.title(TmdbRef::Movie(1)).await;
    assert_eq!(
        refused,
        Err(SourceError::Unsupported("kunci TMDB belum diisi".into()))
    );
    keys.set(CatalogService::Tmdb, Some(KEY));
    assert!(bare.is_on());
    let mut settings = DEFAULTS.settings();
    settings.enabled = false;
    let off = TmdbClient::new(http.clone(), keys, settings);
    assert!(!off.is_on());
    assert!(off.title(TmdbRef::Movie(1)).await.is_err());
    assert!(http.requests().is_empty());
}

#[tokio::test]
async fn a_key_is_checked_before_it_is_saved() {
    let (good, http) = client(HttpResponse::new(200, r#"{"success":true}"#));
    assert_eq!(good.check_key("calon").await, Ok(()));
    let request = &http.requests()[0];
    assert!(request.url.ends_with("/3/authentication"));
    assert_eq!(request.header("authorization"), Some("Bearer calon"));
    let (bad, _) = client(HttpResponse::new(401, fixtures::tmdb("rejected.json")));
    assert!(bad.check_key("calon").await.is_err());
}
