use std::sync::Arc;

use application::ports::MetadataCatalog;
use application::testing::FakeClock;
use domain::error::SourceError;
use domain::media::MediaKind;
use serde_json::{Value, json};

use super::AniListCatalog;
use super::catalog_test_support::OCTOBER_2026;
use super::title_cache::normalized;
use crate::http::{FakeHttp, HttpRequest, HttpResponse, ResponseCache};
use crate::storage::Database;

const DAY: u64 = 24 * 60 * 60;

fn asked_titles(request: &HttpRequest) -> Vec<String> {
    let body: Value = serde_json::from_str(request.body.as_deref().unwrap()).unwrap();
    let variables = body["variables"].as_object().unwrap();
    let mut asked: Vec<(usize, String)> = variables
        .iter()
        .filter_map(|(key, value)| {
            let index = key.strip_prefix('t')?.parse().ok()?;
            Some((index, value.as_str()?.to_string()))
        })
        .collect();
    asked.sort();
    asked.into_iter().map(|(_, title)| title).collect()
}

fn answering(request: &HttpRequest) -> Result<HttpResponse, SourceError> {
    let mut data = serde_json::Map::new();
    for (index, title) in asked_titles(request).iter().enumerate() {
        let media = if title.starts_with("Nobody") {
            json!([])
        } else {
            json!([{ "id": 100 + index, "type": "ANIME", "title": { "romaji": title } }])
        };
        data.insert(format!("m{index}"), json!({ "media": media }));
    }
    Ok(HttpResponse::new(200, json!({ "data": data }).to_string()))
}

struct Rig {
    catalog: AniListCatalog,
    http: Arc<FakeHttp>,
    clock: Arc<FakeClock>,
}

fn rig_with(http: Arc<FakeHttp>) -> Rig {
    let clock = Arc::new(FakeClock::at(OCTOBER_2026));
    let titles = Arc::new(ResponseCache::in_database(
        Database::in_memory().unwrap(),
        "titles",
        clock.clone(),
        500,
    ));
    let catalog = AniListCatalog::new(http.clone(), clock.clone()).with_title_cache(titles);
    Rig {
        catalog,
        http,
        clock,
    }
}

fn rig() -> Rig {
    rig_with(Arc::new(FakeHttp::replying(answering)))
}

fn titles(names: &[&str]) -> Vec<String> {
    names.iter().map(|name| name.to_string()).collect()
}

#[tokio::test]
async fn titles_matched_once_are_not_asked_again() {
    let rig = rig();
    let first = titles(&["Alpha", "Beta"]);
    rig.catalog
        .match_titles(MediaKind::Anime, &first)
        .await
        .unwrap();
    let again = rig
        .catalog
        .match_titles(MediaKind::Anime, &first)
        .await
        .unwrap();
    assert_eq!(rig.http.requests().len(), 1);
    assert_eq!(again[1][0].title.romaji, "Beta");
}

#[tokio::test]
async fn only_the_new_titles_are_asked() {
    let rig = rig();
    rig.catalog
        .match_titles(MediaKind::Anime, &titles(&["Alpha", "Beta"]))
        .await
        .unwrap();
    let mixed = titles(&["Beta", "Gamma", "Alpha"]);
    let found = rig
        .catalog
        .match_titles(MediaKind::Anime, &mixed)
        .await
        .unwrap();
    assert_eq!(asked_titles(&rig.http.requests()[1]), vec!["Gamma"]);
    let names: Vec<&str> = found
        .iter()
        .map(|hits| hits[0].title.romaji.as_str())
        .collect();
    assert_eq!(names, vec!["Beta", "Gamma", "Alpha"]);
}

#[tokio::test]
async fn spacing_and_case_do_not_make_a_new_title() {
    assert_eq!(normalized("  Sousou  no   FRIEREN "), "sousou no frieren");
    let rig = rig();
    rig.catalog
        .match_titles(MediaKind::Anime, &titles(&["Sousou no Frieren"]))
        .await
        .unwrap();
    rig.catalog
        .match_titles(MediaKind::Anime, &titles(&["sousou  NO frieren"]))
        .await
        .unwrap();
    assert_eq!(rig.http.requests().len(), 1);
}

#[tokio::test]
async fn a_title_repeated_in_one_call_is_asked_once() {
    let rig = rig();
    let repeated = titles(&["Alpha", "alpha", "Alpha"]);
    let found = rig
        .catalog
        .match_titles(MediaKind::Anime, &repeated)
        .await
        .unwrap();
    assert_eq!(asked_titles(&rig.http.requests()[0]), vec!["Alpha"]);
    assert!(found.iter().all(|hits| hits.len() == 1));
}

#[tokio::test]
async fn comics_and_anime_keep_their_own_answers() {
    let rig = rig();
    rig.catalog
        .match_titles(MediaKind::Anime, &titles(&["Alpha"]))
        .await
        .unwrap();
    rig.catalog
        .match_titles(MediaKind::Manga, &titles(&["Alpha"]))
        .await
        .unwrap();
    assert_eq!(rig.http.requests().len(), 2);
}

#[tokio::test]
async fn an_unknown_title_is_asked_again_after_a_day_but_a_known_one_is_kept_a_week() {
    let rig = rig();
    let both = titles(&["Nobody Knows", "Alpha"]);
    rig.catalog
        .match_titles(MediaKind::Anime, &both)
        .await
        .unwrap();
    rig.clock.advance(2 * DAY);
    rig.catalog
        .match_titles(MediaKind::Anime, &both)
        .await
        .unwrap();
    assert_eq!(asked_titles(&rig.http.requests()[1]), vec!["Nobody Knows"]);
    rig.clock.advance(6 * DAY);
    rig.catalog
        .match_titles(MediaKind::Anime, &both)
        .await
        .unwrap();
    assert_eq!(
        asked_titles(&rig.http.requests()[2]),
        vec!["Nobody Knows", "Alpha"]
    );
}

#[tokio::test]
async fn a_failed_request_is_not_remembered() {
    let replies = vec![
        Ok(HttpResponse::new(503, "down")),
        answering(&HttpRequest::post_json(
            "https://x.test",
            json!({ "variables": { "t0": "Alpha" } }).to_string(),
        )),
    ];
    let rig = rig_with(Arc::new(FakeHttp::scripted(replies)));
    let first = rig
        .catalog
        .match_titles(MediaKind::Anime, &titles(&["Alpha"]))
        .await;
    assert!(first.is_err());
    let second = rig
        .catalog
        .match_titles(MediaKind::Anime, &titles(&["Alpha"]))
        .await
        .unwrap();
    assert_eq!(second[0][0].title.romaji, "Alpha");
    assert_eq!(rig.http.requests().len(), 2);
}
