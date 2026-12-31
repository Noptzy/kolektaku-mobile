use serde::Deserialize;

use super::page::RawPageInfo;
use super::summary::RawSummary;

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RawAiringPage {
    pub page_info: Option<RawPageInfo>,
    pub airing_schedules: Vec<RawAiringEntry>,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RawAiringEntry {
    pub airing_at: u64,
    pub episode: u32,
    pub media: RawSummary,
}
