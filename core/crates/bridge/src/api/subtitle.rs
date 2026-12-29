use crate::dto::cues::{CueDto, CuePlanDto};
use crate::dto::stream::HeaderDto;
use crate::error::BridgeError;
use crate::service::subtitle;
use crate::state::global;

pub async fn fetch_cues(
    url: String,
    headers: Vec<HeaderDto>,
    language: Option<String>,
    position_ms: u64,
    translate: bool,
) -> Result<CuePlanDto, BridgeError> {
    subtitle::cues(
        global()?,
        &url,
        &headers,
        language.as_deref(),
        position_ms,
        translate,
    )
    .await
}

pub async fn arrange_cues(
    lines: Vec<CueDto>,
    language: Option<String>,
    position_ms: u64,
    translate: bool,
) -> Result<CuePlanDto, BridgeError> {
    let lines = subtitle::cleaned(&lines);
    Ok(subtitle::plan(
        global()?,
        lines,
        language.as_deref(),
        position_ms,
        translate,
    )
    .await)
}
