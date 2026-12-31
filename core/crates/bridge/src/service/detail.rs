use std::sync::Arc;

use application::detail::{ListUnits, MediaView, MediaViewer};
use application::library::AdoptEntries;
use application::ports::{DetailSnapshots, MetadataCatalog, StoredView};
use domain::media::{MediaId, MediaKind, MediaRef};
use domain::source::{ItemId, SourceId};

use crate::dto::media::{MediaKindDto, MediaRefDto, MediaSummaryDto};
use crate::dto::sources::{DetailViewDto, SourceLinkDto, UnitsDto, links_dto, view_dto};
use crate::error::BridgeError;
use crate::state::AppState;

pub async fn media_detail<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
) -> Result<DetailViewDto, BridgeError> {
    let kind: MediaKind = kind.into();
    let reference = target.require()?;
    let view = fetch_view(state, state.catalog.clone(), kind, &reference).await?;
    let mut shown = view_dto(&view, &state.directory);
    let MediaRef::Source { .. } = reference else {
        return Ok(shown);
    };
    if let (MediaView::Catalog(found), Some(catalog)) = (&view, &mut shown.catalog) {
        catalog.matching = true;
        let _ = AdoptEntries::new(state.library.clone())
            .execute(kind, &reference, &found.detail.summary)
            .await;
    }
    Ok(shown)
}

pub async fn media_detail_from<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    catalog: Arc<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
) -> Result<DetailViewDto, BridgeError> {
    let view = fetch_view(state, catalog, kind.into(), &target.require()?).await?;
    Ok(view_dto(&view, &state.directory))
}

async fn fetch_view<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    catalog: Arc<C>,
    kind: MediaKind,
    reference: &MediaRef,
) -> Result<MediaView, BridgeError> {
    let resolver = Arc::new(state.resolver(kind));
    let viewer = MediaViewer::new(catalog, resolver, state.directory.clone());
    let view = viewer.execute(kind, reference).await?;
    let stored = StoredView {
        view: view.clone(),
        fetched_at_secs: state.clock.now_secs(),
    };
    let _ = state
        .detail_snapshots
        .write_view(kind, reference, stored)
        .await;
    Ok(view)
}

pub async fn glance<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
) -> Result<Option<DetailViewDto>, BridgeError> {
    let kind: MediaKind = kind.into();
    let resolver = Arc::new(state.resolver(kind));
    let viewer = MediaViewer::new(state.catalog.clone(), resolver, state.directory.clone());
    let view = viewer.glance(kind, &target.require()?).await?;
    Ok(view.map(|view| {
        let mut shown = view_dto(&MediaView::Catalog(Box::new(view)), &state.directory);
        if let Some(catalog) = &mut shown.catalog {
            catalog.matching = true;
        }
        shown
    }))
}

pub async fn season_chain<C: MetadataCatalog>(
    state: &AppState<C>,
    id: u64,
    title: Option<&str>,
) -> Result<Vec<MediaSummaryDto>, BridgeError> {
    let id = MediaId::new(id).ok_or_else(|| BridgeError::not_found("the title has no id"))?;
    let seasons = state.catalog.season_chain(id, title).await?;
    Ok(seasons.iter().map(Into::into).collect())
}

pub async fn units<C: MetadataCatalog>(
    state: &AppState<C>,
    target: &MediaRefDto,
    source: Option<String>,
) -> Result<UnitsDto, BridgeError> {
    let list = ListUnits::new(
        state.links.clone(),
        state.directory.clone(),
        state.health.clone(),
    );
    let source = source.map(SourceId::new);
    let reference = target.require()?;
    let view = list.execute(&reference, source.as_ref()).await?;
    let _ = state
        .detail_snapshots
        .write_units(&reference, view.clone())
        .await;
    Ok(UnitsDto::from(&view))
}

pub async fn select_source<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
    source: &str,
    item: &str,
) -> Result<Vec<SourceLinkDto>, BridgeError> {
    let resolver = state.resolver(kind.into());
    let resolved = resolver
        .choose(&target.require()?, SourceId::new(source), ItemId::new(item))
        .await?;
    Ok(links_dto(&resolved, &state.directory))
}

pub async fn forget_match<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    kind: MediaKindDto,
    target: &MediaRefDto,
) -> Result<(), BridgeError> {
    Ok(state
        .resolver(kind.into())
        .forget(&target.require()?)
        .await?)
}
