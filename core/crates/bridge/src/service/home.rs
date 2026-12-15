use std::sync::Arc;

use application::catalog::HomeParts;
use application::ports::MetadataCatalog;
use infrastructure::storage::SqliteHomeSnapshots;

use super::home_feed::sync_feed;
use crate::dto::home::{HomePartDto, HomePartOutcomeDto};
use crate::dto::media::MediaKindDto;
use crate::error::BridgeError;
use crate::state::AppState;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Asker {
    Screen,
    Background,
}

fn parts<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    force: bool,
) -> HomeParts<C, SqliteHomeSnapshots> {
    parts_for(state, kind, force, Asker::Screen)
}

fn parts_for<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    force: bool,
    asker: Asker,
) -> HomeParts<C, SqliteHomeSnapshots> {
    let catalog = match (force, asker) {
        (true, _) => state.fresh_catalog.clone(),
        (false, Asker::Background) => state.background_catalog.clone(),
        (false, Asker::Screen) => state.catalog.clone(),
    };
    HomeParts::new(
        catalog,
        state.active_sources(kind.into()),
        state.home_snapshots.clone(),
        Arc::clone(&state.clock),
    )
    .with_matcher(state.background_catalog.clone())
}

pub async fn stored<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    part: HomePartDto,
) -> Option<HomePartOutcomeDto> {
    let outcome = parts(state, kind, false)
        .stored(kind.into(), part.into())
        .await?;
    Some(HomePartOutcomeDto::from(&outcome))
}

pub async fn refresh<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    part: HomePartDto,
    force: bool,
) -> Result<HomePartOutcomeDto, BridgeError> {
    refresh_for(state, kind, part, force, Asker::Screen).await
}

pub async fn refresh_for<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    part: HomePartDto,
    force: bool,
    asker: Asker,
) -> Result<HomePartOutcomeDto, BridgeError> {
    sync_feed(state).await;
    let _turn = state.home_locks.hold(kind.into(), part.into()).await;
    let outcome = parts_for(state, kind, force, asker)
        .refresh(kind.into(), part.into(), force)
        .await?;
    Ok(HomePartOutcomeDto::from(&outcome))
}

pub async fn quick_latest<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
) -> HomePartOutcomeDto {
    let outcome = parts(state, kind, false).quick_latest(kind.into()).await;
    HomePartOutcomeDto::from(&outcome)
}
