use crate::dto::prepare::PrepareSummaryDto;
use crate::error::BridgeError;
use crate::service::prepare;
use crate::state::global;

pub async fn prepare_ahead(budget_secs: u32) -> Result<PrepareSummaryDto, BridgeError> {
    Ok(prepare::prepare_ahead(global()?, u64::from(budget_secs)).await)
}
