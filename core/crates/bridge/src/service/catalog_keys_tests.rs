use std::sync::Arc;

use domain::error::SourceError;
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::config::{CatalogKeys, CatalogService};
use infrastructure::http::HttpResponse;

use super::catalog_keys::{current, load_keys, remove, save};
use super::service_support::{Folder, ScriptedHttp, state};
use crate::dto::catalog_keys::{CatalogKeysDto, CatalogServiceDto, KeyVerdictDto};
use crate::state::AppState;

const NONE: CatalogKeysDto = CatalogKeysDto {
    tmdb: false,
    mal: false,
};

async fn answering(
    folder: &Folder,
    reply: Result<HttpResponse, SourceError>,
) -> AppState<application::testing::FakeCatalog> {
    let http = Arc::new(ScriptedHttp(reply));
    state(folder)
        .await
        .with_catalog_access(CatalogAccess::new(http.clone(), http, &[]))
}

#[tokio::test]
async fn an_accepted_key_is_used_at_once_and_survives_a_restart() {
    let folder = Folder::new();
    let state = answering(&folder, Ok(HttpResponse::new(200, "{}"))).await;
    assert_eq!(current(&state), NONE);
    let verdict = save(&state, CatalogServiceDto::Tmdb, " uji ").await;
    assert_eq!(verdict.unwrap(), KeyVerdictDto::Accepted);
    assert!(current(&state).tmdb && !current(&state).mal);
    let reloaded = CatalogKeys::default();
    load_keys(state.library.as_ref(), &reloaded).await;
    assert_eq!(reloaded.get(CatalogService::Tmdb).as_deref(), Some("uji"));
}

#[tokio::test]
async fn a_rejected_key_is_not_kept() {
    let folder = Folder::new();
    let state = answering(&folder, Ok(HttpResponse::new(403, "{}"))).await;
    let verdict = save(&state, CatalogServiceDto::Mal, "salah").await;
    assert_eq!(verdict.unwrap(), KeyVerdictDto::Rejected);
    assert_eq!(current(&state), NONE);
}

#[tokio::test]
async fn a_key_that_could_not_be_checked_is_kept_and_can_be_removed() {
    let folder = Folder::new();
    let down = Err(SourceError::Network("down".into()));
    let state = answering(&folder, down).await;
    let verdict = save(&state, CatalogServiceDto::Mal, "uji").await;
    assert_eq!(verdict.unwrap(), KeyVerdictDto::Unchecked);
    assert!(current(&state).mal);
    remove(&state, CatalogServiceDto::Mal).await.unwrap();
    assert_eq!(current(&state), NONE);
    let reloaded = CatalogKeys::default();
    load_keys(state.library.as_ref(), &reloaded).await;
    assert!(!reloaded.is_set(CatalogService::Mal));
}
