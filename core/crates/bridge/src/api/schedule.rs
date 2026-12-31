use crate::dto::schedule::ScheduledTitleDto;
use crate::error::BridgeError;
use crate::service::schedule;
use crate::state::global;

pub async fn schedule_list(
    from_secs: i64,
    to_secs: i64,
) -> Result<Vec<ScheduledTitleDto>, BridgeError> {
    schedule::list(global()?, from_secs, to_secs).await
}
