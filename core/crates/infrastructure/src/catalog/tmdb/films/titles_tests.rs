use std::sync::Arc;

use application::ports::FilmCatalog;
use domain::film::{FilmKind, FilmRef, FilmShelf};

use crate::catalog::tmdb::{DEFAULTS, TmdbClient};
use crate::config::{CatalogKeys, CatalogService};
use crate::fixtures;
use crate::http::{FakeHttp, HttpRequest, HttpResponse};

const PAGE_ID: &str = r#"{"page":1,"total_pages":1,"results":[
    {"id":1,"title":"Perang Bintang","original_title":"Star Wars","original_language":"en","overview":"Kisah."},
    {"id":2,"title":"Parasit","original_title":"\uae30\uc0dd\ucda9","original_language":"ko"},
    {"id":3,"title":"Pengabdi Setan","original_title":"Pengabdi Setan","original_language":"id"},
    {"id":4,"title":"Rumah Kertas","original_title":"La casa de papel","original_language":"es"}]}"#;
const PAGE_EN: &str = r#"{"page":1,"total_pages":1,"results":[
    {"id":2,"title":"Parasite"},{"id":3,"title":"Satan's Slaves"},
    {"id":4,"title":"\uae30"},{"id":1,"title":"Star Wars","overview":"A story."}]}"#;
const SHOW_ID: &str = r#"{"name":"Tanya Saul","original_name":"Better Call Saul","original_language":"en",
    "overview":"Kisah Jimmy.","created_by":[{"id":9,"name":"\u5c71"}],
    "aggregate_credits":{"cast":[{"id":7,"name":"\u795e\u6728"},{"id":8,"name":"Bob"}]},"seasons":[{"season_number":1,"name":"Awal","episode_count":10}],
    "recommendations":{"page":1,"total_pages":1,"results":[{"id":2,"name":"Parasit","original_language":"ko"}]}}"#;
const SHOW_EN: &str = r#"{"name":"Better Call Saul","overview":"The story of Jimmy.","created_by":[{"id":9,"name":"Yamada"}],
    "aggregate_credits":{"cast":[{"id":8,"name":"Robert"},{"id":7,"name":"Kamiki"}]},
    "seasons":[{"season_number":1,"name":"The Beginning","episode_count":10}],
    "recommendations":{"page":1,"total_pages":1,"results":[{"id":2,"name":"Parasite"}]}}"#;

fn client(indonesian: String, english: Option<&'static str>) -> (TmdbClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::replying(move |request: &HttpRequest| {
        Ok(match (request.url.contains("language=en-US"), english) {
            (false, _) => HttpResponse::new(200, indonesian.clone()),
            (true, Some(body)) => HttpResponse::new(200, body),
            (true, None) => HttpResponse::new(503, ""),
        })
    }));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Tmdb, Some("kunci-uji"));
    let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
    (client, http)
}

async fn titles(english: Option<&'static str>) -> Vec<String> {
    let (films, _) = client(PAGE_ID.into(), english);
    let page = films.shelf(FilmKind::Movie, FilmShelf::Popular, 1).await;
    let page = page.unwrap();
    assert_eq!(page.cards[0].overview.as_deref(), Some("Kisah."));
    page.cards.into_iter().map(|card| card.title).collect()
}

#[tokio::test]
async fn lists_keep_original_or_english_names_and_indonesian_stories() {
    assert_eq!(
        titles(Some(PAGE_EN)).await,
        ["Star Wars", "Parasite", "Pengabdi Setan", "Rumah Kertas"]
    );
}

#[tokio::test]
async fn without_the_english_page_a_list_still_shows() {
    assert_eq!(
        titles(None).await,
        ["Star Wars", "Parasit", "Pengabdi Setan", "Rumah Kertas"]
    );
}

#[tokio::test]
async fn a_series_keeps_its_name_and_tells_its_story_in_indonesian() {
    let (films, _) = client(SHOW_ID.into(), Some(SHOW_EN));
    let show = films.film(FilmRef::series(1)).await.unwrap();
    assert_eq!(show.card.title, "Better Call Saul");
    assert_eq!(show.original_title, None);
    assert_eq!(show.overview, "Kisah Jimmy.");
    assert_eq!(show.seasons[0].name, "The Beginning");
    assert_eq!(show.related[0].title, "Parasite");
    let cast: Vec<&str> = show.cast.iter().map(|one| one.name.as_str()).collect();
    assert_eq!(cast, ["Kamiki", "Bob"]);
    assert_eq!(show.facts.crew[0].name, "Yamada");
}

#[tokio::test]
async fn an_english_film_needs_one_request() {
    let (films, http) = client(fixtures::tmdb("film.json"), None);
    let film = films.film(FilmRef::movie(693_134)).await.unwrap();
    assert_eq!(film.card.title, "Dune: Part Two");
    assert_eq!(film.original_title, None);
    assert!(!http.requests().is_empty());
}
