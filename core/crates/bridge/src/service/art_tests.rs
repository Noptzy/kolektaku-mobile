use std::sync::Arc;

use infrastructure::catalog::access::CatalogAccess;
use infrastructure::config::CatalogService;
use infrastructure::http::{HttpClient, HttpResponse};

use super::art;
use super::service_support::{Folder, ScriptedHttp, state_with};
use crate::dto::films::{FilmKindDto, FilmRefDto};

const DUNE: FilmRefDto = FilmRefDto {
    kind: FilmKindDto::Movie,
    id: 693_134,
};

#[tokio::test]
async fn a_film_shows_its_logo_and_an_anime_without_a_link_shows_nothing() {
    let folder = Folder::new();
    let body = r#"{"logos":[{"aspect_ratio":2.5,"iso_639_1":"en","file_path":"/a.png"}]}"#;
    let reply = || ScriptedHttp(Ok(HttpResponse::new(200, body)));
    let http: Arc<dyn HttpClient> = Arc::new(reply());
    let access = CatalogAccess::new(http.clone(), http, &[]);
    access.keys.set(CatalogService::Tmdb, Some("uji"));
    let state = state_with(&folder, Vec::new(), reply())
        .await
        .with_catalog_access(access);
    let film = art::of_film(&state, DUNE).await;
    assert_eq!(film.logo.unwrap().ratio, 2.5);
    assert_eq!(art::of_anime(&state, 1).await.unwrap().logo, None);
    assert!(art::of_anime(&state, 0).await.is_err());
}
