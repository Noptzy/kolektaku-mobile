use crate::dto::media::{MediaKindDto, MediaRefDto, MediaSummaryDto};
use crate::dto::sources::{DetailViewDto, SourceLinkDto, UnitsDto};
use crate::error::BridgeError;
use crate::service::{detail, detail_stored};
use crate::state::global;

pub async fn media_detail(
    kind: MediaKindDto,
    reference: MediaRefDto,
) -> Result<DetailViewDto, BridgeError> {
    detail::media_detail(global()?, kind, &reference).await
}

pub async fn media_detail_glance(
    kind: MediaKindDto,
    reference: MediaRefDto,
) -> Result<Option<DetailViewDto>, BridgeError> {
    detail::glance(global()?, kind, &reference).await
}

pub async fn media_detail_stored(
    kind: MediaKindDto,
    reference: MediaRefDto,
) -> Result<Option<DetailViewDto>, BridgeError> {
    Ok(detail_stored::stored_detail(global()?, kind, &reference).await)
}

pub async fn season_chain(
    id: u64,
    title: Option<String>,
) -> Result<Vec<MediaSummaryDto>, BridgeError> {
    detail::season_chain(global()?, id, title.as_deref()).await
}

pub async fn units_stored(reference: MediaRefDto) -> Result<Option<UnitsDto>, BridgeError> {
    Ok(detail_stored::stored_units(global()?, &reference).await)
}

pub async fn units(
    reference: MediaRefDto,
    source: Option<String>,
) -> Result<UnitsDto, BridgeError> {
    detail::units(global()?, &reference, source).await
}

pub async fn select_source(
    kind: MediaKindDto,
    reference: MediaRefDto,
    source: String,
    item: String,
) -> Result<Vec<SourceLinkDto>, BridgeError> {
    detail::select_source(global()?, kind, &reference, &source, &item).await
}

pub async fn forget_match(kind: MediaKindDto, reference: MediaRefDto) -> Result<(), BridgeError> {
    detail::forget_match(global()?, kind, &reference).await
}
