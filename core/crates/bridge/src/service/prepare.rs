use application::ports::MetadataCatalog;
use application::prepare::plan_targets;

use super::detail::{media_detail_from, units};
use super::home::{Asker, refresh_for};
use super::prepare_targets::{favorite_picks, featured_picks, resume_picks};
use crate::dto::home::HomePartDto;
use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::prepare::PrepareSummaryDto;
use crate::state::AppState;

const PREPARED_KINDS: [MediaKindDto; 3] = [
    MediaKindDto::Anime,
    MediaKindDto::Manga,
    MediaKindDto::Novel,
];
const PREPARED_PARTS: [HomePartDto; 3] = [HomePartDto::Top, HomePartDto::Rest, HomePartDto::Latest];

pub async fn prepare_ahead<C: MetadataCatalog + 'static>(
    state: &AppState<C>,
    budget_secs: u64,
) -> PrepareSummaryDto {
    let deadline = state.clock.now_secs().saturating_add(budget_secs);
    let out_of_time = || state.clock.now_secs() >= deadline;
    let mut summary = PrepareSummaryDto::default();
    for kind in PREPARED_KINDS {
        for part in PREPARED_PARTS {
            if out_of_time() {
                summary.stopped_early = true;
                return summary;
            }
            if refresh_for(state, kind, part, false, Asker::Background)
                .await
                .is_ok()
            {
                summary.home_parts += 1;
            }
        }
    }
    let targets = plan_targets(
        &resume_picks(state).await,
        &favorite_picks(state).await,
        &featured_picks(state).await,
    );
    for target in targets {
        if out_of_time() {
            summary.stopped_early = true;
            return summary;
        }
        let media = MediaRefDto::from(&target.media);
        let catalog = state.background_catalog.clone();
        if media_detail_from(state, catalog, target.kind.into(), &media)
            .await
            .is_ok()
        {
            summary.details += 1;
        }
        if target.with_units && units(state, &media, None).await.is_ok() {
            summary.units += 1;
        }
    }
    summary
}
