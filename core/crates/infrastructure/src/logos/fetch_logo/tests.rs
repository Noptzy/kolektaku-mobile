use std::sync::Arc;

use application::testing::FakeClock;
use domain::error::SourceError;

use super::{LOGO_KEEP_SECS, find_logo};
use crate::http::{FakeHttp, HttpRequest, HttpResponse, ResponseCache};
use crate::storage::Database;

const HOME: &str = "https://site.test/";

fn cache(clock: Arc<FakeClock>) -> ResponseCache {
    ResponseCache::in_database(Database::in_memory().unwrap(), "logos", clock, 50)
}

fn site(request: &HttpRequest) -> Result<HttpResponse, SourceError> {
    match request.url.as_str() {
        HOME => Ok(HttpResponse::new(
            200,
            r#"<link rel="icon" href="/f16.png" sizes="16x16"><link rel="manifest" href="/m.json">"#,
        )),
        "https://site.test/m.json" => Ok(HttpResponse::new(
            200,
            r#"{"icons":[{"src":"/i192.png","sizes":"192x192"}]}"#,
        )),
        _ => Ok(HttpResponse::new(404, "")),
    }
}

#[tokio::test]
async fn the_sharpest_small_icon_of_the_site_is_found_and_kept() {
    let clock = Arc::new(FakeClock::at(1_000));
    let cache = cache(clock.clone());
    let http = FakeHttp::replying(site);
    let found = find_logo(&http, &cache, "logo:a", HOME).await;
    assert_eq!(found.as_deref(), Some("https://site.test/i192.png"));
    let again = find_logo(&http, &cache, "logo:a", HOME).await;
    assert_eq!(again, found);
    assert_eq!(http.requests().len(), 2);
}

#[tokio::test]
async fn a_site_without_icons_falls_back_to_its_favicon() {
    let clock = Arc::new(FakeClock::at(1_000));
    let http = FakeHttp::always(HttpResponse::new(200, "<html></html>"));
    let found = find_logo(&http, &cache(clock), "logo:b", HOME).await;
    assert_eq!(found.as_deref(), Some("https://site.test/favicon.ico"));
}

#[tokio::test]
async fn a_network_failure_is_not_remembered() {
    let clock = Arc::new(FakeClock::at(1_000));
    let cache = cache(clock);
    let offline = FakeHttp::scripted(vec![Err(SourceError::Network("offline".into()))]);
    assert_eq!(find_logo(&offline, &cache, "logo:c", HOME).await, None);
    let online = FakeHttp::replying(site);
    assert!(find_logo(&online, &cache, "logo:c", HOME).await.is_some());
}

#[tokio::test]
async fn a_kept_logo_is_looked_up_again_after_thirty_days() {
    let clock = Arc::new(FakeClock::at(1_000));
    let cache = cache(clock.clone());
    let http = FakeHttp::replying(site);
    find_logo(&http, &cache, "logo:d", HOME).await;
    clock.advance(LOGO_KEEP_SECS);
    find_logo(&http, &cache, "logo:d", HOME).await;
    assert_eq!(http.requests().len(), 4);
}
