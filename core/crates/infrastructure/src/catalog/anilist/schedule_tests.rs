use std::sync::Arc;

use application::ports::AiringCalendar;
use domain::media::{MediaFormat, MediaId, TitleTarget};
use domain::schedule::AirSpan;
use serde_json::{Value, json};

use super::catalog_test_support::{OCTOBER_2026, catalog_over, catalog_replying, sent_variables};
use crate::http::{FakeHttp, HttpResponse};

fn entry(id: u64, at: u64, episode: u32, adult: bool) -> Value {
    json!({ "airingAt": at, "episode": episode, "media": {
        "id": id, "type": "ANIME", "title": { "romaji": "Judul", "english": "Title" },
        "format": "TV", "averageScore": 82, "isAdult": adult, "genres": ["Drama"],
        "coverImage": { "large": "cover" }, "bannerImage": "wide", "synopsis": "Cerita"
    }})
}

fn page(entries: Vec<Value>, more: bool) -> Value {
    json!({ "pageInfo": { "hasNextPage": more }, "airingSchedules": entries })
}

fn span() -> AirSpan {
    AirSpan::new(1_000, 5_000).unwrap()
}

#[tokio::test]
async fn an_airing_carries_its_hour_episode_and_pictures() {
    let body = json!({ "data": { "p01": page(vec![entry(7, 2_000, 13, false)], false) } });
    let (catalog, http) = catalog_replying(body.to_string());
    let found = catalog.airings(span()).await.unwrap();
    let title = &found[0];
    assert_eq!(title.target, TitleTarget::Anime(MediaId::new(7).unwrap()));
    assert!(title.timed);
    assert_eq!((title.at_secs, title.episode), (2_000, Some(13)));
    assert_eq!(title.title_english.as_deref(), Some("Title"));
    assert_eq!(title.wide_url.as_deref(), Some("wide"));
    assert_eq!(title.format, Some(MediaFormat::Tv));
    assert_eq!(title.score, Some(8.2));
    let asked = sent_variables(&http, 0);
    assert_eq!(
        (&asked["after"], &asked["before"]),
        (&json!(999), &json!(5_000))
    );
}

#[tokio::test]
async fn adult_titles_never_reach_the_schedule() {
    let entries = vec![entry(1, 2_000, 1, true), entry(2, 2_100, 1, false)];
    let body = json!({ "data": { "p01": page(entries, false) } });
    let (catalog, _) = catalog_replying(body.to_string());
    let found = catalog.airings(span()).await.unwrap();
    assert_eq!(found.len(), 1);
}

#[tokio::test]
async fn a_full_group_of_pages_asks_for_the_next_group_in_order() {
    let http = Arc::new(FakeHttp::replying(|request| {
        let body = request.body.as_deref().unwrap_or_default();
        let data = if body.contains("p01:") {
            json!({ "p01": page(vec![entry(1, 2_000, 1, false)], true),
                "p04": page(vec![entry(2, 3_000, 1, false)], true) })
        } else {
            json!({ "p05": page(vec![entry(3, 4_000, 1, false)], false) })
        };
        Ok(HttpResponse::new(200, json!({ "data": data }).to_string()))
    }));
    let catalog = catalog_over(http.clone(), OCTOBER_2026);
    let found = catalog.airings(span()).await.unwrap();
    let times: Vec<u64> = found.iter().map(|title| title.at_secs).collect();
    assert_eq!(times, vec![2_000, 3_000, 4_000]);
    assert_eq!(http.requests().len(), 2);
}
