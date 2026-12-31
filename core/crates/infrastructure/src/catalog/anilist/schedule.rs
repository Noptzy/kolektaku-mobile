use std::collections::BTreeMap;

use application::ports::{AiringCalendar, BoxFuture};
use domain::error::SourceError;
use domain::media::TitleTarget;
use domain::schedule::{AirSpan, ScheduledTitle};
use serde_json::json;

use super::catalog::{AniListCatalog, parse};
use super::mapper::visible_summary;
use super::queries::named_summary_fragment;
use super::schema::{RawAiringEntry, RawAiringPage};

const PAGES_AT_ONCE: u32 = 4;
const MOST_PAGES: u32 = 12;
const PAGE_SIZE: u32 = 50;

fn schedule_query(first: u32) -> String {
    let pages: String = (first..first + PAGES_AT_ONCE)
        .map(|page| {
            format!(
                "p{page:02}: Page(page: {page}, perPage: {PAGE_SIZE}) {{ pageInfo {{ hasNextPage }} airingSchedules(airingAt_greater: $after, airingAt_lesser: $before, sort: TIME) {{ airingAt episode media {{ ...R }} }} }}\n  "
            )
        })
        .collect();
    format!(
        "query Schedule($after: Int, $before: Int) {{\n  {pages}\n}}\n{}",
        named_summary_fragment("R", true, false)
    )
}

fn scheduled(entry: RawAiringEntry) -> Option<ScheduledTitle> {
    let media = visible_summary(entry.media)?;
    let target = TitleTarget::Anime(media.id);
    let mut title = ScheduledTitle::new(target, media.title.romaji, entry.airing_at);
    title.title_english = media.title.english;
    title.cover_url = media.cover_url;
    title.wide_url = media.banner_url;
    title.synopsis = media.synopsis;
    title.genres = media.genres;
    title.format = media.format;
    title.score = media.score;
    title.timed = true;
    title.episode = Some(entry.episode).filter(|episode| *episode > 0);
    Some(title)
}

impl AniListCatalog {
    async fn schedule(&self, span: AirSpan) -> Result<Vec<ScheduledTitle>, SourceError> {
        let variables =
            json!({ "after": span.from_secs.saturating_sub(1), "before": span.to_secs });
        let mut found = Vec::new();
        for first in (1..=MOST_PAGES).step_by(PAGES_AT_ONCE as usize) {
            let data = self
                .graphql
                .run(&schedule_query(first), variables.clone())
                .await?;
            let pages: BTreeMap<String, RawAiringPage> = parse(data, "schedule")?;
            let mut goes_on = false;
            for page in pages.into_values() {
                goes_on = page
                    .page_info
                    .and_then(|info| info.has_next_page)
                    .unwrap_or(false);
                found.extend(page.airing_schedules.into_iter().filter_map(scheduled));
            }
            if !goes_on {
                break;
            }
        }
        Ok(found)
    }
}

impl AiringCalendar for AniListCatalog {
    fn airings(&self, span: AirSpan) -> BoxFuture<'_, Result<Vec<ScheduledTitle>, SourceError>> {
        Box::pin(self.schedule(span))
    }
}
