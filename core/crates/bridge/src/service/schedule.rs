use application::ports::MetadataCatalog;
use application::schedule::ListSchedule;
use domain::schedule::AirSpan;

use crate::dto::schedule::ScheduledTitleDto;
use crate::error::BridgeError;
use crate::state::AppState;

fn span(from_secs: i64, to_secs: i64) -> Option<AirSpan> {
    AirSpan::new(u64::try_from(from_secs).ok()?, u64::try_from(to_secs).ok()?)
}

pub async fn list<C: MetadataCatalog>(
    state: &AppState<C>,
    from_secs: i64,
    to_secs: i64,
) -> Result<Vec<ScheduledTitleDto>, BridgeError> {
    let span = span(from_secs, to_secs)
        .ok_or_else(|| BridgeError::not_found("the schedule needs a start before its end"))?;
    let found = ListSchedule::new(state.calendars.clone())
        .execute(span)
        .await?;
    Ok(found.into_iter().map(Into::into).collect())
}
