use application::ports::{DetailSnapshots, MetadataCatalog};

use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::sources::{DetailViewDto, UnitsDto, view_dto};
use crate::state::AppState;

pub async fn stored_detail<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
) -> Option<DetailViewDto> {
    let reference = target.require().ok()?;
    let stored = state
        .detail_snapshots
        .read_view(kind.into(), &reference)
        .await
        .ok()
        .flatten()?;
    Some(view_dto(&stored.view, &state.directory))
}

pub async fn stored_units<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    target: &MediaRefDto,
) -> Option<UnitsDto> {
    let reference = target.require().ok()?;
    let stored = state
        .detail_snapshots
        .read_units(&reference)
        .await
        .ok()
        .flatten()?;
    Some(UnitsDto::from(&stored))
}
