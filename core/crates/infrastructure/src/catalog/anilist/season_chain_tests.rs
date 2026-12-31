use std::sync::Arc;

use application::ports::MetadataCatalog;
use domain::error::SourceError;
use domain::media::MediaId;
use serde_json::{Value, json};

use super::catalog_test_support::{OCTOBER_2026, catalog_failing_with, catalog_over};
use crate::http::{FakeHttp, HttpRequest, HttpResponse};

fn title(id: u64) -> Value {
    json!({ "id": id, "type": "ANIME", "title": { "romaji": format!("Season {id}") } })
}

fn links(id: u64, last: u64, node: &dyn Fn(u64) -> Value) -> Value {
    let mut edges = vec![
        json!({ "relationType": "SIDE_STORY", "node": node(900 + id) }),
        json!({ "relationType": "PREQUEL", "node": { "id": 800 + id, "type": "MANGA", "title": {} } }),
    ];
    if id > 1 {
        edges.push(json!({ "relationType": "PREQUEL", "node": node(id - 1) }));
    }
    if id < last {
        edges.push(json!({ "relationType": "SEQUEL", "node": node(id + 1) }));
    }
    json!({ "edges": edges })
}

fn season(id: u64, last: u64) -> Value {
    let near = |id: u64| {
        let mut near = title(id);
        near["relations"] = links(id, last, &title);
        near
    };
    let mut season = title(id);
    season["relations"] = links(id, last, &near);
    season
}

fn asked_ids(request: &HttpRequest) -> Vec<u64> {
    let body: Value = serde_json::from_str(request.body.as_deref().unwrap()).unwrap();
    serde_json::from_value(body["variables"]["ids"].clone()).unwrap()
}

fn asked_name(request: &HttpRequest) -> Option<String> {
    let body: Value = serde_json::from_str(request.body.as_deref().unwrap()).unwrap();
    let name = body["variables"]["name"].as_str().map(String::from);
    let family = body["query"].as_str().unwrap().contains("family: Page(");
    assert_eq!(family, name.is_some());
    name
}

fn reply(media: Vec<Value>) -> HttpResponse {
    let body = json!({ "data": { "near": { "media": media } } });
    HttpResponse::new(200, body.to_string())
}

fn line_of(last: u64) -> Arc<FakeHttp> {
    Arc::new(FakeHttp::replying(move |request| {
        let ids = asked_ids(request);
        Ok(reply(ids.into_iter().map(|id| season(id, last)).collect()))
    }))
}

async fn chain_from(http: Arc<FakeHttp>, start: u64) -> Vec<u64> {
    let found = catalog_over(http, OCTOBER_2026)
        .season_chain(MediaId::new(start).unwrap(), None)
        .await
        .unwrap();
    found.iter().map(|season| season.id.get()).collect()
}

#[tokio::test]
async fn every_season_is_found_in_order_from_any_season() {
    for start in [1, 4, 7, 9] {
        let found = chain_from(line_of(9), start).await;
        assert_eq!(found, (1..=9).collect::<Vec<_>>(), "from {start}");
    }
}

#[tokio::test]
async fn a_short_line_needs_one_request() {
    let http = line_of(3);
    assert_eq!(chain_from(http.clone(), 2).await, vec![1, 2, 3]);
    assert_eq!(http.requests().len(), 1);
}

#[tokio::test]
async fn no_season_is_asked_for_twice() {
    let http = line_of(9);
    chain_from(http.clone(), 4).await;
    let mut asked: Vec<u64> = http.requests().iter().flat_map(asked_ids).collect();
    let all = asked.len();
    asked.sort_unstable();
    asked.dedup();
    assert_eq!(asked.len(), all);
}

#[tokio::test]
async fn an_endless_line_stops_after_eight_requests() {
    let http = line_of(5_000);
    assert!(!chain_from(http.clone(), 700).await.is_empty());
    assert!(http.requests().len() <= 8);
}

#[tokio::test]
async fn a_failure_halfway_keeps_the_seasons_already_found() {
    let http = Arc::new(FakeHttp::replying(|request| {
        let ids = asked_ids(request);
        if ids != [4] {
            return Ok(HttpResponse::new(500, "down"));
        }
        Ok(reply(vec![season(4, 9)]))
    }));
    assert_eq!(chain_from(http, 4).await, vec![3, 4, 5]);
}

#[tokio::test]
async fn a_failure_at_the_start_is_reported() {
    let catalog = catalog_failing_with(HttpResponse::new(500, "down"));
    let found = catalog.season_chain(MediaId::new(1).unwrap(), None).await;
    assert!(matches!(found, Err(SourceError::Unavailable(_))));
}

#[tokio::test]
async fn adult_entries_stay_out() {
    let http = Arc::new(FakeHttp::replying(|_| {
        let mut open = season(1, 2);
        for edge in open["relations"]["edges"].as_array_mut().unwrap() {
            edge["node"]["isAdult"] = json!(true);
        }
        Ok(reply(vec![open]))
    }));
    assert_eq!(chain_from(http, 1).await, vec![1]);
}

fn family_of(last: u64, listed: std::ops::RangeInclusive<u64>) -> Arc<FakeHttp> {
    Arc::new(FakeHttp::replying(move |request| {
        let near: Vec<Value> = asked_ids(request)
            .into_iter()
            .map(|id| season(id, last))
            .collect();
        let mut data = json!({ "near": { "media": near } });
        if asked_name(request).is_some() {
            let family: Vec<Value> = listed
                .clone()
                .map(|id| {
                    let mut member = title(id);
                    member["relations"] = links(id, last, &title);
                    member
                })
                .collect();
            data["family"] = json!({ "media": family });
        }
        Ok(HttpResponse::new(200, json!({ "data": data }).to_string()))
    }))
}

async fn named_chain(http: Arc<FakeHttp>, start: u64, name: &str) -> Vec<u64> {
    let found = catalog_over(http, OCTOBER_2026)
        .season_chain(MediaId::new(start).unwrap(), Some(name))
        .await
        .unwrap();
    found.iter().map(|season| season.id.get()).collect()
}

#[tokio::test]
async fn a_long_line_needs_one_request_when_the_title_is_known() {
    for start in [1, 6, 12] {
        let http = family_of(12, 1..=12);
        let found = named_chain(http.clone(), start, "Season 12: The Last Part").await;
        assert_eq!(found, (1..=12).collect::<Vec<_>>(), "from {start}");
        assert_eq!(http.requests().len(), 1);
    }
}

#[tokio::test]
async fn seasons_the_name_does_not_find_are_asked_for_by_number() {
    let http = family_of(9, 4..=6);
    let found = named_chain(http.clone(), 5, "Hero Academy 5").await;
    assert_eq!(found, (1..=9).collect::<Vec<_>>());
    let names: Vec<_> = http.requests().iter().map(asked_name).collect();
    assert_eq!(names[0].as_deref(), Some("Hero Academy"));
    assert!(names.len() > 1 && names[1..].iter().all(Option::is_none));
}

#[tokio::test]
async fn others_that_share_the_name_stay_out() {
    let lone = Arc::new(FakeHttp::replying(|_| {
        let mut stranger = title(77);
        stranger["relations"] = links(1, 1, &title);
        let data = json!({
            "near": { "media": [season(2, 3)] },
            "family": { "media": [stranger] },
        });
        Ok(HttpResponse::new(200, json!({ "data": data }).to_string()))
    }));
    assert_eq!(named_chain(lone, 2, "Hero Academy").await, vec![1, 2, 3]);
}
