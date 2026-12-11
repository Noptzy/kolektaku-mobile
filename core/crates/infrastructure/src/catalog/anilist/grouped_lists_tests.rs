use application::ports::MetadataCatalog;
use domain::error::SourceError;
use domain::media::{MediaKind, MediaListKind};
use serde_json::{Value, json};

use super::catalog_test_support::{OCTOBER_2026, catalog_replying, sent_query, sent_variables};
use super::grouped_lists::{grouped_lists, split_pages};

fn media(id: u64, title: &str) -> Value {
    json!({ "id": id, "type": "ANIME", "title": { "romaji": title } })
}

fn page_of(items: Vec<Value>) -> Value {
    json!({ "pageInfo": { "currentPage": 1, "hasNextPage": true }, "media": items })
}

fn declared_variables(query: &str) -> Vec<String> {
    let header = query.split(") {").next().unwrap();
    header
        .split('$')
        .skip(1)
        .map(|part| part.split(':').next().unwrap().to_string())
        .collect()
}

#[test]
fn one_query_holds_one_page_per_list() {
    let lists = [MediaListKind::Trending, MediaListKind::Popular];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    assert!(grouped.query.contains("trending: Page("));
    assert!(grouped.query.contains("popular: Page("));
    assert_eq!(grouped.query.matches(": Page(").count(), 2);
}

#[test]
fn only_the_fragments_in_use_are_sent() {
    let lists = [MediaListKind::Trending, MediaListKind::Popular];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    assert!(grouped.query.contains("fragment R on Media"));
    assert!(grouped.query.contains("fragment S on Media"));
    assert!(!grouped.query.contains("fragment RP on Media"));
}

#[test]
fn every_declared_variable_is_used() {
    let lists = [
        MediaListKind::Trending,
        MediaListKind::TopRated,
        MediaListKind::NewThisWeek,
        MediaListKind::FinishedThisWeek,
        MediaListKind::Returning,
    ];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    for name in declared_variables(&grouped.query) {
        let uses = grouped.query.matches(&format!("${name}")).count();
        assert!(uses >= 2, "${name} is declared but never used");
    }
}

#[test]
fn each_list_keeps_its_own_filters_under_its_alias() {
    let lists = [MediaListKind::TopRated, MediaListKind::Seasonal];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    let variables = &grouped.variables;
    assert_eq!(variables["type"], "ANIME");
    assert_eq!(variables["country"], "JP");
    assert_eq!(variables["topRated_status"], "RELEASING");
    assert_eq!(variables["topRated_sort"], json!(["SCORE_DESC"]));
    assert!(variables["seasonal_season"].is_string());
    assert!(variables.get("topRated_season").is_none());
}

#[test]
fn comics_are_kept_away_from_novels_in_a_group() {
    let lists = [MediaListKind::Trending, MediaListKind::Popular];
    let grouped = grouped_lists(MediaKind::Manga, &lists, OCTOBER_2026, "MANGA");
    assert_eq!(grouped.variables["type"], "MANGA");
    assert_eq!(grouped.variables["notFormats"], json!(["NOVEL"]));
    assert!(grouped.variables.get("country").is_none());
}

#[test]
fn pages_come_back_in_the_order_asked_and_a_missing_list_is_empty() {
    let lists = [MediaListKind::Trending, MediaListKind::Popular];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    let data = json!({ "popular": page_of(vec![media(1, "Alpha")]) });
    let pages = split_pages(data, &grouped).unwrap();
    assert!(pages[0].items.is_empty());
    assert_eq!(pages[1].items[0].title.romaji, "Alpha");
    assert!(pages[1].has_next_page);
}

#[test]
fn the_returning_list_keeps_only_titles_with_a_prequel() {
    let lists = [MediaListKind::Returning];
    let grouped = grouped_lists(MediaKind::Anime, &lists, OCTOBER_2026, "ANIME");
    let mut sequel = media(2, "Sequel");
    sequel["prequels"] = json!({ "edges": [{ "relationType": "PREQUEL" }] });
    let data = json!({ "returning": page_of(vec![media(1, "Fresh"), sequel]) });
    let pages = split_pages(data, &grouped).unwrap();
    let titles: Vec<&str> = pages[0]
        .items
        .iter()
        .map(|item| item.title.romaji.as_str())
        .collect();
    assert_eq!(titles, vec!["Sequel"]);
}

#[tokio::test]
async fn the_catalog_fetches_a_group_in_one_request() {
    let body = json!({ "data": {
        "trending": page_of(vec![media(1, "Alpha")]),
        "popular": page_of(vec![media(2, "Beta"), media(3, "Gamma")]),
    }});
    let (catalog, http) = catalog_replying(body.to_string());
    let lists = [MediaListKind::Trending, MediaListKind::Popular];
    let pages = catalog.lists(MediaKind::Anime, &lists).await.unwrap();
    assert_eq!(http.requests().len(), 1);
    assert_eq!((pages[0].items.len(), pages[1].items.len()), (1, 2));
    assert!(sent_query(&http, 0).starts_with("query HomeLists("));
    assert_eq!(sent_variables(&http, 0)["trending_perPage"], 20);
}

#[tokio::test]
async fn a_seasonal_list_is_refused_for_comics() {
    let (catalog, http) = catalog_replying("{}".to_string());
    let lists = [MediaListKind::Seasonal];
    let error = catalog.lists(MediaKind::Manga, &lists).await.unwrap_err();
    assert!(matches!(error, SourceError::Unsupported(_)));
    assert!(http.requests().is_empty());
}
