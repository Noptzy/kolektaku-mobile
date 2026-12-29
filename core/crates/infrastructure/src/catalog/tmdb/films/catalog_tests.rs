use std::sync::Arc;

use application::ports::FilmCatalog;
use domain::error::SourceError;
use domain::film::{FilmKind, FilmRef, FilmShelf};

use crate::catalog::tmdb::{DEFAULTS, TmdbClient};
use crate::config::{CatalogKeys, CatalogService};
use crate::fixtures;
use crate::http::{FakeHttp, HttpResponse};

fn client(body: String) -> (TmdbClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, body)));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Tmdb, Some("kunci-uji"));
    let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
    (client, http)
}

#[tokio::test]
async fn a_shelf_and_a_search_return_cards() {
    let (films, http) = client(fixtures::tmdb("films.json"));
    let shelf = films.shelf(FilmKind::Movie, FilmShelf::Popular, 1).await;
    let found = FilmCatalog::search(&films, FilmKind::Movie, "dune".into(), 1).await;
    assert_eq!(shelf.unwrap().cards.len(), 1);
    assert_eq!(found.unwrap().cards[0].reference, FilmRef::movie(693_134));
    let asked: Vec<String> = http.requests().into_iter().map(|one| one.url).collect();
    assert!(asked[0].contains("/movie/popular") && asked[1].contains("/search/movie"));
}

#[tokio::test]
async fn a_film_with_a_synopsis_is_asked_once() {
    let (films, http) = client(fixtures::tmdb("film.json"));
    let film = films.film(FilmRef::movie(693_134)).await.unwrap();
    assert!(!film.overview.is_empty());
    assert_eq!(http.requests().len(), 1);
}

#[tokio::test]
async fn a_film_without_an_indonesian_synopsis_asks_for_the_english_one() {
    let (films, http) = client(r#"{"title":"A","overview":""}"#.into());
    films.film(FilmRef::movie(1)).await.unwrap();
    let asked: Vec<String> = http.requests().into_iter().map(|one| one.url).collect();
    assert_eq!(asked.len(), 2);
    assert!(asked[1].contains("language=en-US"));
}

#[tokio::test]
async fn a_list_with_unreadable_titles_asks_for_the_english_names() {
    let body = r#"{"page":1,"total_pages":1,"results":[{"id":1,"title":"\uae30\uc0dd\ucda9"}]}"#;
    let (films, http) = client(body.into());
    films
        .shelf(FilmKind::Movie, FilmShelf::Popular, 1)
        .await
        .unwrap();
    let asked: Vec<String> = http.requests().into_iter().map(|one| one.url).collect();
    assert_eq!(asked.len(), 2);
    assert!(asked[0].contains("language=id-ID") && asked[1].contains("language=en-US"));
}

#[tokio::test]
async fn a_season_becomes_episodes_with_their_air_day() {
    let (films, _) = client(fixtures::tmdb("season.json"));
    let episodes = films.episodes(1399, 1).await.unwrap();
    assert_eq!(episodes.len(), 10);
    assert_eq!(episodes[0].title.as_deref(), Some("Winter Is Coming"));
    assert_eq!(episodes[0].air_day, Some(15_081));
    assert_eq!(episodes[0].minutes, Some(62));
    assert_eq!(episodes[0].score, Some(8.1));
    assert!(
        episodes[0]
            .overview
            .as_deref()
            .unwrap()
            .starts_with("Jon Arryn")
    );
}

#[tokio::test]
async fn without_a_key_the_shelf_says_so() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
    let films = TmdbClient::new(http.clone(), Arc::default(), DEFAULTS.settings());
    let answer = films.shelf(FilmKind::Movie, FilmShelf::Popular, 1).await;
    assert!(matches!(answer, Err(SourceError::Unsupported(_))));
    assert!(http.requests().is_empty());
}
