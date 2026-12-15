use std::collections::HashMap;

use domain::error::SourceError;
use domain::media::{MediaKind, MediaSummary};

use super::graphql::GraphQl;
use super::matching::{MATCH_CHUNK, match_all};
use crate::http::ResponseCache;

const DAY_SECS: u64 = 24 * 60 * 60;
const KNOWN_TITLE_SECS: u64 = 7 * DAY_SECS;
const UNKNOWN_TITLE_SECS: u64 = DAY_SECS;

pub fn normalized(title: &str) -> String {
    title
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
        .to_lowercase()
}

fn key_of(kind: MediaKind, title: &str) -> String {
    format!("{}:{}", kind.as_str(), normalized(title))
}

async fn remembered(
    cache: &ResponseCache,
    kind: MediaKind,
    title: &str,
) -> Option<Vec<MediaSummary>> {
    let hit = cache.lookup(&key_of(kind, title)).await?;
    let found: Vec<MediaSummary> = serde_json::from_str(&hit.body).ok()?;
    let keep_for = if found.is_empty() {
        UNKNOWN_TITLE_SECS
    } else {
        KNOWN_TITLE_SECS
    };
    (hit.age_secs < keep_for).then_some(found)
}

async fn split_known(
    cache: &ResponseCache,
    kind: MediaKind,
    titles: &[String],
) -> (HashMap<String, Vec<MediaSummary>>, Vec<String>) {
    let mut known = HashMap::new();
    let mut missing: Vec<String> = Vec::new();
    for title in titles {
        let key = normalized(title);
        if known.contains_key(&key) || missing.iter().any(|seen| normalized(seen) == key) {
            continue;
        }
        match remembered(cache, kind, title).await {
            Some(found) => {
                known.insert(key, found);
            }
            None => missing.push(title.clone()),
        }
    }
    (known, missing)
}

pub async fn match_remembered(
    graphql: &GraphQl,
    cache: &ResponseCache,
    kind: MediaKind,
    titles: &[String],
) -> Result<Vec<Vec<MediaSummary>>, SourceError> {
    let (mut known, missing) = split_known(cache, kind, titles).await;
    let mut failure = None;
    for chunk in missing.chunks(MATCH_CHUNK) {
        match match_all(graphql, kind, chunk).await {
            Ok(found) => {
                for (title, results) in chunk.iter().zip(found) {
                    if let Ok(body) = serde_json::to_string(&results) {
                        cache.store(&key_of(kind, title), &body).await;
                    }
                    known.insert(normalized(title), results);
                }
            }
            Err(error) => {
                failure.get_or_insert(error);
            }
        }
    }
    if let Some(error) = failure.filter(|_| known.is_empty() && !titles.is_empty()) {
        return Err(error);
    }
    Ok(titles
        .iter()
        .map(|title| known.get(&normalized(title)).cloned().unwrap_or_default())
        .collect())
}
