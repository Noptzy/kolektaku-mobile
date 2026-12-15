use domain::error::SourceError;
use domain::media::{MediaKind, MediaPage};
use serde::de::DeserializeOwned;
use serde_json::Value;

use super::graphql::GraphQl;
use super::mapper::visible_summaries;
use super::schema::{RawListResponse, RawSummary};

pub fn media_type(kind: MediaKind) -> &'static str {
    match kind {
        MediaKind::Anime => "ANIME",
        MediaKind::Manga | MediaKind::Novel => "MANGA",
    }
}

pub fn parse<T: DeserializeOwned>(data: Value, what: &str) -> Result<T, SourceError> {
    serde_json::from_value(data).map_err(|error| {
        SourceError::MarkupChanged(format!("catalog {what} data is invalid: {error}"))
    })
}

pub async fn fetch_page(
    graphql: &GraphQl,
    query: String,
    variables: Value,
    requested: u32,
    keep: fn(&RawSummary) -> bool,
) -> Result<MediaPage, SourceError> {
    let data = graphql.run(&query, variables).await?;
    let mut response: RawListResponse = parse(data, "list")?;
    response.page.media.retain(keep);
    let info = response.page.page_info;
    Ok(MediaPage {
        items: visible_summaries(response.page.media),
        page: info
            .as_ref()
            .and_then(|info| info.current_page)
            .unwrap_or(requested),
        has_next_page: info.and_then(|info| info.has_next_page).unwrap_or(false),
    })
}

pub fn keep_all(_: &RawSummary) -> bool {
    true
}
