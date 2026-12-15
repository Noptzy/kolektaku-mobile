use domain::error::SourceError;
use domain::media::{MediaKind, MediaListKind, MediaPage};
use serde_json::{Map, Value};

use super::catalog::{media_type, parse};
use super::graphql::GraphQl;
use super::list_request::list_request;
use super::mapper::visible_summaries;
use super::queries::named_summary_fragment;
use super::schema::{RawPage, RawSummary};

const SHARED_VARIABLES: [(&str, &str); 4] = [
    ("type", "MediaType"),
    ("country", "CountryCode"),
    ("formats", "[MediaFormat]"),
    ("notFormats", "[MediaFormat]"),
];

const OWN_VARIABLES: [(&str, &str); 7] = [
    ("perPage", "Int"),
    ("sort", "[MediaSort]"),
    ("status", "MediaStatus"),
    ("startFrom", "FuzzyDateInt"),
    ("endFrom", "FuzzyDateInt"),
    ("season", "MediaSeason"),
    ("year", "Int"),
];

pub fn alias_of(list: MediaListKind) -> &'static str {
    match list {
        MediaListKind::Trending => "trending",
        MediaListKind::Seasonal => "seasonal",
        MediaListKind::Popular => "popular",
        MediaListKind::TopRated => "topRated",
        MediaListKind::NewThisWeek => "newThisWeek",
        MediaListKind::FinishedThisWeek => "finishedThisWeek",
        MediaListKind::Returning => "returning",
    }
}

fn fragment_name(rich: bool, prequels: bool) -> &'static str {
    match (rich, prequels) {
        (false, false) => "S",
        (true, false) => "R",
        (false, true) => "SP",
        (true, true) => "RP",
    }
}

fn page_selection(alias: &str, fragment: &str) -> String {
    format!(
        "{alias}: Page(page: 1, perPage: ${alias}_perPage) {{ pageInfo {{ currentPage hasNextPage }} media(type: $type, sort: ${alias}_sort, isAdult: false, countryOfOrigin: $country, season: ${alias}_season, seasonYear: ${alias}_year, status: ${alias}_status, startDate_greater: ${alias}_startFrom, endDate_greater: ${alias}_endFrom, format_in: $formats, format_not_in: $notFormats) {{ ...{fragment} }} }}"
    )
}

pub struct GroupedLists {
    pub query: String,
    pub variables: Value,
    lists: Vec<(MediaListKind, bool)>,
}

pub fn grouped_lists(
    kind: MediaKind,
    lists: &[MediaListKind],
    now_secs: u64,
    type_name: &str,
) -> GroupedLists {
    let mut variables = Map::new();
    let mut declared: Vec<String> = SHARED_VARIABLES
        .iter()
        .map(|(name, kind)| format!("${name}: {kind}"))
        .collect();
    let mut selections = Vec::new();
    let mut fragments: Vec<(&str, bool, bool)> = Vec::new();
    let mut planned = Vec::new();
    for list in lists {
        let request = list_request(kind, *list, 1, now_secs, type_name);
        let alias = alias_of(*list);
        for (name, _) in SHARED_VARIABLES {
            if let Some(value) = request.variables.get(name) {
                variables.insert(name.to_string(), value.clone());
            }
        }
        for (name, kind) in OWN_VARIABLES {
            declared.push(format!("${alias}_{name}: {kind}"));
            if let Some(value) = request.variables.get(name) {
                variables.insert(format!("{alias}_{name}"), value.clone());
            }
        }
        let fragment = fragment_name(request.rich, request.prequels);
        if !fragments.iter().any(|(known, ..)| *known == fragment) {
            fragments.push((fragment, request.rich, request.prequels));
        }
        selections.push(page_selection(alias, fragment));
        planned.push((*list, request.prequels));
    }
    let bodies: String = fragments
        .iter()
        .map(|(name, rich, prequels)| named_summary_fragment(name, *rich, *prequels))
        .collect();
    GroupedLists {
        query: format!(
            "query HomeLists({}) {{\n  {}\n}}\n{bodies}",
            declared.join(", "),
            selections.join("\n  ")
        ),
        variables: Value::Object(variables),
        lists: planned,
    }
}

fn empty_page() -> MediaPage {
    MediaPage {
        items: Vec::new(),
        page: 1,
        has_next_page: false,
    }
}

pub fn split_pages(mut data: Value, grouped: &GroupedLists) -> Result<Vec<MediaPage>, SourceError> {
    grouped
        .lists
        .iter()
        .map(|(list, prequels)| {
            let raw = data
                .get_mut(alias_of(*list))
                .map(Value::take)
                .unwrap_or(Value::Null);
            if raw.is_null() {
                return Ok(empty_page());
            }
            let mut page: RawPage = parse(raw, "grouped list")?;
            if *prequels {
                page.media.retain(RawSummary::has_prequel);
            }
            let info = page.page_info;
            Ok(MediaPage {
                items: visible_summaries(page.media),
                page: info
                    .as_ref()
                    .and_then(|info| info.current_page)
                    .unwrap_or(1),
                has_next_page: info.and_then(|info| info.has_next_page).unwrap_or(false),
            })
        })
        .collect()
}

pub async fn fetch_grouped(
    graphql: &GraphQl,
    kind: MediaKind,
    lists: &[MediaListKind],
    now_secs: u64,
) -> Result<Vec<MediaPage>, SourceError> {
    if kind != MediaKind::Anime && lists.contains(&MediaListKind::Seasonal) {
        return Err(SourceError::Unsupported(
            "seasonal lists exist for anime only".into(),
        ));
    }
    if lists.is_empty() {
        return Ok(Vec::new());
    }
    let grouped = grouped_lists(kind, lists, now_secs, media_type(kind));
    let data = graphql
        .run(&grouped.query, grouped.variables.clone())
        .await?;
    split_pages(data, &grouped)
}
