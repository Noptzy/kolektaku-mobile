use std::sync::Arc;

use application::ports::{TorrentIndex, TorrentQuery};
use domain::error::SourceError;

use super::NyaaIndex;
use crate::http::{FakeHttp, HttpResponse};

const FEED: &str = include_str!("../../../fixtures/nyaa/search.xml");

fn query(titles: &[&str]) -> TorrentQuery {
    TorrentQuery {
        catalog_id: Some(1),
        titles: titles.iter().map(|title| title.to_string()).collect(),
        episode: 3,
    }
}

#[tokio::test]
async fn the_index_is_searched_by_title_and_episode_in_english_translations_only() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, FEED)));
    let index = NyaaIndex::new(http.clone(), "https://nyaa.si/");
    let found = index
        .releases(query(&[
            "Sousou no Frieren",
            "Frieren: Beyond Journey's End",
            "Third",
        ]))
        .await
        .unwrap();
    assert_eq!(found.len(), 6);
    let asked: Vec<String> = http
        .requests()
        .iter()
        .map(|request| request.url.clone())
        .collect();
    assert_eq!(asked.len(), 2);
    assert_eq!(
        asked[0],
        "https://nyaa.si/?page=rss&q=Sousou+no+Frieren+03&c=1_2&f=0"
    );
    assert!(asked.iter().all(|url| url.contains("&c=1_2&")));
}

#[tokio::test]
async fn a_block_page_is_reported_as_changed_markup() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(
        200,
        "<html>Internet Positif</html>",
    )));
    let outcome = NyaaIndex::new(http, "https://nyaa.si")
        .releases(query(&["X"]))
        .await;
    assert!(matches!(outcome, Err(SourceError::MarkupChanged(_))));
}
