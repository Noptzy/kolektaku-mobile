use domain::error::SourceError;
use domain::media::EpisodeInfo;
use serde_json::Value;

use super::facts::add_facts;
use super::scores::drop_weak_scores;
use crate::http::{HttpClient, HttpRequest};

const BASE: &str = "https://api.ani.zip/mappings?anilist_id=";

pub fn mappings_url(anilist_id: u64) -> String {
    format!("{BASE}{anilist_id}")
}

fn picture_of(number: &str, entry: &Value) -> Option<EpisodeInfo> {
    let number: u32 = number.parse().ok()?;
    let image = entry.get("image")?.as_str()?.trim();
    if !image.starts_with("https://") {
        return None;
    }
    let title = entry
        .pointer("/title/en")
        .and_then(Value::as_str)
        .unwrap_or_default()
        .trim()
        .replace('`', "'");
    let mut picture = EpisodeInfo::new(f64::from(number), title);
    picture.thumbnail_url = Some(image.to_string());
    add_facts(&mut picture, entry);
    Some(picture)
}

pub fn parse_episode_pictures(body: &str) -> Vec<EpisodeInfo> {
    let Ok(root) = serde_json::from_str::<Value>(body) else {
        return Vec::new();
    };
    let Some(episodes) = root.get("episodes").and_then(Value::as_object) else {
        return Vec::new();
    };
    let mut pictures: Vec<EpisodeInfo> = episodes
        .iter()
        .filter_map(|(number, entry)| picture_of(number, entry))
        .collect();
    pictures.sort_by(|a, b| a.number.total_cmp(&b.number));
    drop_weak_scores(&mut pictures);
    pictures
}

pub fn parse_kitsu_id(body: &str) -> Option<u64> {
    serde_json::from_str::<Value>(body)
        .ok()?
        .pointer("/mappings/kitsu_id")?
        .as_u64()
}

pub async fn fetch_mappings(http: &dyn HttpClient, anilist_id: u64) -> Result<String, SourceError> {
    let response = http
        .send(HttpRequest::get(mappings_url(anilist_id)))
        .await?;
    if !response.is_success() {
        return Err(SourceError::Unavailable(format!(
            "episode mappings answered {}",
            response.status
        )));
    }
    Ok(response.body)
}

pub async fn pictured_episodes(http: &dyn HttpClient, anilist_id: u64) -> Vec<EpisodeInfo> {
    fetch_mappings(http, anilist_id)
        .await
        .map(|body| parse_episode_pictures(&body))
        .unwrap_or_default()
}

pub async fn kitsu_id(http: &dyn HttpClient, anilist_id: u64) -> Result<Option<u64>, SourceError> {
    Ok(parse_kitsu_id(&fetch_mappings(http, anilist_id).await?))
}

#[cfg(test)]
mod tests {
    use super::*;

    const MAPPINGS: &str = include_str!("../../../fixtures/anizip/mappings.json");

    #[test]
    fn numbered_episodes_with_a_picture_are_read_and_specials_are_left_out() {
        let pictures = parse_episode_pictures(MAPPINGS);
        let numbers: Vec<f64> = pictures.iter().map(|item| item.number).collect();
        assert_eq!(numbers, [1.0, 3.0]);
        assert_eq!(pictures[0].title, "The Journey's End");
        assert!(
            pictures[0]
                .thumbnail_url
                .as_deref()
                .is_some_and(|url| url.starts_with("https://artworks.thetvdb.com/"))
        );
    }

    #[test]
    fn an_unexpected_answer_gives_no_pictures() {
        assert!(parse_episode_pictures("not json").is_empty());
        assert!(parse_episode_pictures("{\"episodes\":[]}").is_empty());
        assert_eq!(
            mappings_url(154587),
            "https://api.ani.zip/mappings?anilist_id=154587"
        );
    }

    #[test]
    fn the_kitsu_id_is_read_from_the_mappings() {
        assert_eq!(parse_kitsu_id(MAPPINGS), Some(46474));
        assert_eq!(parse_kitsu_id("{}"), None);
    }
}
