use std::collections::HashMap;

use serde::Deserialize;

#[derive(Debug, Deserialize)]
pub struct RawTitle {
    #[serde(rename = "id")]
    pub _id: u64,
    pub overview: Option<String>,
    pub backdrop_path: Option<String>,
    #[serde(default)]
    pub seasons: Vec<RawSpan>,
    pub videos: Option<RawVideos>,
    #[serde(rename = "watch/providers")]
    pub providers: Option<RawProviders>,
}

#[derive(Debug, Deserialize)]
pub struct RawSpan {
    pub season_number: u32,
    pub air_date: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RawVideos {
    pub results: Vec<RawVideo>,
}

#[derive(Debug, Deserialize)]
pub struct RawVideo {
    pub key: Option<String>,
    pub site: Option<String>,
    #[serde(rename = "type")]
    pub kind: Option<String>,
    pub official: Option<bool>,
}

#[derive(Debug, Deserialize)]
pub struct RawProviders {
    pub results: HashMap<String, RawRegion>,
}

#[derive(Debug, Deserialize)]
pub struct RawRegion {
    pub link: Option<String>,
    #[serde(default)]
    pub flatrate: Vec<RawProvider>,
    #[serde(default)]
    pub free: Vec<RawProvider>,
    #[serde(default)]
    pub ads: Vec<RawProvider>,
}

#[derive(Debug, Deserialize)]
pub struct RawProvider {
    pub provider_name: String,
    #[serde(default)]
    pub display_priority: u32,
}

#[derive(Debug, Deserialize)]
pub struct RawSeason {
    pub season_number: u32,
    pub overview: Option<String>,
    pub episodes: Vec<RawEpisode>,
}

#[derive(Debug, Deserialize)]
pub struct RawEpisode {
    pub episode_number: u32,
    pub name: Option<String>,
    pub air_date: Option<String>,
    pub still_path: Option<String>,
    pub overview: Option<String>,
    pub runtime: Option<u32>,
    pub vote_average: Option<f64>,
    #[serde(default)]
    pub vote_count: u32,
}

#[derive(Debug, Deserialize)]
pub struct RawFound {
    pub movie_results: Vec<RawHit>,
    pub tv_results: Vec<RawHit>,
}

#[derive(Debug, Deserialize)]
pub struct RawHit {
    pub id: u64,
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    #[test]
    fn the_documented_answers_fit_the_schema() {
        let title: RawTitle = serde_json::from_str(&fixtures::tmdb("show.json")).unwrap();
        assert_eq!(title.seasons.len(), 9);
        assert!(title.providers.unwrap().results.contains_key("ID"));
        let season: RawSeason = serde_json::from_str(&fixtures::tmdb("season.json")).unwrap();
        assert_eq!(season.episodes.len(), 10);
        let found: RawFound = serde_json::from_str(&fixtures::tmdb("find.json")).unwrap();
        assert_eq!(found.movie_results[0].id, 934_433);
    }

    #[test]
    fn a_season_without_its_episode_list_is_a_changed_answer() {
        assert!(serde_json::from_str::<RawSeason>(r#"{"season_number":1}"#).is_err());
    }
}
