use std::sync::Arc;

use application::ports::SourceProvider;
use application::testing::FakeClock;
use domain::error::SourceError;
use domain::media::MediaKind;
use domain::source::{ItemId, SourceOrder, SourceSearch, StreamSupport};

use super::KomikuSource;
use super::contract::route;
use crate::http::{FakeHttp, HttpRequest, HttpResponse};

const SITE: &str = "https://komiku.example";

fn over(http: Arc<FakeHttp>) -> KomikuSource {
    KomikuSource::new(http, Arc::new(FakeClock::at(0)), SITE, 5).unwrap()
}

fn site() -> (KomikuSource, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::replying(|request: &HttpRequest| {
        Ok(match route(&request.url) {
            Some(body) => HttpResponse::new(200, body),
            None => HttpResponse::new(404, ""),
        })
    }));
    (over(http.clone()), http)
}

#[test]
fn describes_itself_as_a_manga_source_with_pages() {
    let (source, _) = site();
    let info = source.info();
    assert_eq!(info.id.as_str(), "komiku");
    assert_eq!(info.kind, MediaKind::Manga);
    assert_eq!(info.capabilities.stream, StreamSupport::None);
    assert!(source.pages().is_some() && source.video().is_none());
}

#[tokio::test]
async fn latest_and_search_ask_for_the_page_they_were_given() {
    let (source, http) = site();
    let latest = source.latest(2).await.unwrap();
    assert!(!latest.items.is_empty() && latest.total_pages > latest.page);
    assert_eq!(latest.page, 2);
    let mut search = SourceSearch::new("chainsaw");
    search.page = 3;
    let found = source.search(search).await.unwrap();
    assert_eq!(found.items[0].title, "Chainsaw Man");
    assert_eq!(found.page, 3);
    let asked = http.requests();
    assert!(asked[0].url.ends_with("sort=latest&per_page=24&page=2"));
    assert!(asked[1].url.ends_with("search?q=chainsaw&page=3"));
}

fn numbered(request: &HttpRequest) -> HttpResponse {
    let page = request.url.split("&page=").nth(1).unwrap();
    let page = page.split('&').next().unwrap();
    let item = |name: &str| format!(r#"{{"slug":"{page}{name}","title":"{page}{name}"}}"#);
    let items = [item("a"), item("b")].join(",");
    let body = format!(r#"{{"items":[{items}],"per_page":24,"total":60}}"#);
    HttpResponse::new(200, body)
}

#[tokio::test]
async fn a_backwards_order_reads_the_shelf_from_its_end() {
    let http = Arc::new(FakeHttp::replying(|request: &HttpRequest| {
        Ok(numbered(request))
    }));
    let source = over(http);
    for order in [SourceOrder::Za, SourceOrder::Oldest] {
        let first = source.by_genre("action".into(), 1, order).await.unwrap();
        let titles: Vec<&str> = first.items.iter().map(|item| item.title.as_str()).collect();
        assert_eq!(titles, vec!["3b", "3a"]);
        assert_eq!((first.page, first.total_pages), (1, 3));
        let beyond = source.by_genre("action".into(), 4, order).await.unwrap();
        assert!(beyond.items.is_empty());
    }
    let forward = source.by_genre("action".into(), 1, SourceOrder::Az).await;
    assert_eq!(forward.unwrap().items[0].title, "1a");
}

#[tokio::test]
async fn genres_are_listed_and_bad_slugs_never_hit_the_network() {
    let (source, http) = site();
    assert!(source.genres().await.unwrap().len() > 60);
    let before = http.requests().len();
    let bad = source.by_genre("../x".into(), 1, SourceOrder::Newest).await;
    assert!(matches!(bad, Err(SourceError::NotFound(_))));
    assert_eq!(http.requests().len(), before);
}

#[tokio::test]
async fn an_old_bookmark_still_leads_to_every_chapter_and_its_pages() {
    let (source, http) = site();
    let item = ItemId::new("123213-chainsaw-man");
    let detail = source.detail(item.clone()).await.unwrap();
    assert_eq!(detail.item.title, "Chainsaw Man");
    let units = source.units(item).await.unwrap();
    assert_eq!((units.len(), detail.unit_count), (232, Some(232)));
    let reader = source.pages().unwrap();
    let pages = reader.chapter_pages(units[0].id.clone()).await.unwrap();
    assert_eq!(pages.pages.len(), 30);
    assert_eq!(http.requests().len(), 3);
    let invalid = reader.chapter_pages("a/b".into()).await;
    assert!(matches!(invalid, Err(SourceError::NotFound(_))));
}

#[tokio::test]
async fn a_series_without_chapters_is_a_markup_change_for_units() {
    let source = over(Arc::new(FakeHttp::always(HttpResponse::new(
        200,
        r#"{"chapters":[]}"#,
    ))));
    let result = source.units(ItemId::new("x")).await;
    assert!(matches!(result, Err(SourceError::MarkupChanged(_))));
}

#[tokio::test]
async fn http_problems_become_typed_errors() {
    let source = over(Arc::new(FakeHttp::always(HttpResponse::new(404, ""))));
    let latest = source.latest(1).await;
    assert!(matches!(latest, Err(SourceError::NotFound(_))));
    let detail = source.detail(ItemId::new("../x")).await;
    assert!(matches!(detail, Err(SourceError::NotFound(_))));
}

#[test]
fn refuses_addresses_that_are_not_web_addresses() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "")));
    let result = KomikuSource::new(http, Arc::new(FakeClock::at(0)), "nonsense", 1);
    assert!(matches!(result, Err(SourceError::Unsupported(_))));
}
