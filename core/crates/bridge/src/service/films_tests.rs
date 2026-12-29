use std::sync::Arc;

use application::testing::FakeCatalog;
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::config::CatalogService;
use infrastructure::http::{HttpClient, HttpResponse};

use super::films;
use super::service_support::{Folder, ScriptedHttp, state_with};
use crate::dto::film_detail::FilmProgressDto;
use crate::dto::films::{FilmKindDto, FilmRefDto, FilmShelfDto, FilmTargetDto};
use crate::error::BridgeErrorKind;
use crate::state::AppState;

const DUNE: FilmRefDto = FilmRefDto {
    kind: FilmKindDto::Movie,
    id: 693_134,
};

async fn answering(folder: &Folder, body: &str) -> AppState<FakeCatalog> {
    let reply = || ScriptedHttp(Ok(HttpResponse::new(200, body)));
    let http: Arc<dyn HttpClient> = Arc::new(reply());
    let access = CatalogAccess::new(http.clone(), http, &[]);
    access.keys.set(CatalogService::Tmdb, Some("uji"));
    state_with(folder, Vec::new(), reply())
        .await
        .with_catalog_access(access)
}

fn watched(reference: FilmRefDto, episode: u32, position_secs: f64) -> FilmProgressDto {
    FilmProgressDto {
        target: FilmTargetDto {
            reference,
            season: u32::from(episode > 0),
            episode,
        },
        title: "Judul".into(),
        poster_url: None,
        position_secs,
        length_secs: 100.0,
        finished: false,
    }
}

#[tokio::test]
async fn films_are_browsed_with_the_saved_key() {
    let folder = Folder::new();
    let body = r#"{"page":1,"total_pages":2,"results":[{"id":693134,"title":"Dune"}]}"#;
    let state = answering(&folder, body).await;
    let page = films::browse(&state, FilmKindDto::Movie, FilmShelfDto::Popular, "", 1)
        .await
        .unwrap();
    assert!(page.has_next);
    assert_eq!(page.cards[0].reference, DUNE);
}

#[tokio::test]
async fn a_detail_and_a_season_are_read() {
    let folder = Folder::new();
    let state = answering(&folder, r#"{"title":"Dune","overview":"Sinopsis"}"#).await;
    assert_eq!(
        films::detail(&state, DUNE).await.unwrap().card.title,
        "Dune"
    );
    let body = r#"{"season_number":1,"episodes":[
        {"episode_number":1,"name":"Pilot"},
        {"episode_number":2,"name":"Nanti","air_date":"2099-01-01"}]}"#;
    let state = answering(&folder, body).await;
    let episodes = films::episodes(&state, 1396, 1).await.unwrap();
    assert_eq!(episodes.len(), 1);
    assert_eq!(episodes[0].title.as_deref(), Some("Pilot"));
}

#[tokio::test]
async fn a_film_opens_with_a_page_for_the_player() {
    let folder = Folder::new();
    let state = answering(&folder, r#"{"available":true,"quality":"4K"}"#).await;
    let playback = films::open(&state, watched(DUNE, 0, 0.0).target)
        .await
        .unwrap();
    assert!(playback.html.contains("<iframe"));
    let state = answering(&folder, r#"{"available":false}"#).await;
    let refused = films::open(&state, watched(DUNE, 0, 0.0).target).await;
    assert_eq!(refused.unwrap_err().kind, BridgeErrorKind::NotFound);
}

#[tokio::test]
async fn what_was_watched_is_kept_until_it_is_forgotten() {
    let folder = Folder::new();
    let state = answering(&folder, "{}").await;
    films::save_progress(&state, watched(DUNE, 0, 40.0))
        .await
        .unwrap();
    assert_eq!(films::waiting(&state).await.unwrap().len(), 1);
    let kept = films::progress_of(&state, DUNE).await.unwrap();
    assert_eq!(kept[0].position_secs, 40.0);
    films::forget(&state, DUNE).await.unwrap();
    assert!(films::waiting(&state).await.unwrap().is_empty());
}
