use std::sync::Arc;

use application::catalog::HomeParts;
use application::ports::MetadataCatalog;
use infrastructure::storage::SqliteHomeSnapshots;

use crate::dto::home::{HomePartDto, HomePartOutcomeDto};
use crate::dto::media::MediaKindDto;
use crate::error::BridgeError;
use crate::state::AppState;

fn parts<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    force: bool,
) -> HomeParts<C, SqliteHomeSnapshots> {
    let catalog = if force {
        state.fresh_catalog.clone()
    } else {
        state.catalog.clone()
    };
    HomeParts::new(
        catalog,
        state.active_sources(kind.into()),
        state.home_snapshots.clone(),
        Arc::clone(&state.clock),
    )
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
    let _turn = state.home_locks.hold(kind.into(), part.into()).await;
    let outcome = parts(state, kind, force)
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
