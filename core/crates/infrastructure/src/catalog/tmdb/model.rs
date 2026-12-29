use domain::media::{ExternalLink, Trailer};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum TmdbRef {
    Movie(u64),
    Show(u64),
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct TmdbFound {
    pub movies: Vec<u64>,
    pub shows: Vec<u64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct SeasonSpan {
    pub number: u32,
    pub starts: i64,
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct TmdbTitle {
    pub overview: Option<String>,
    pub backdrop_url: Option<String>,
    pub trailer: Option<Trailer>,
    pub providers: Vec<ExternalLink>,
    pub seasons: Vec<SeasonSpan>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TmdbEpisode {
    pub number: u32,
    pub day: Option<i64>,
    pub title: Option<String>,
    pub still_url: Option<String>,
    #[serde(default)]
    pub overview: Option<String>,
    #[serde(default)]
    pub minutes: Option<u32>,
    #[serde(default)]
    pub score: Option<f64>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TmdbSeason {
    pub number: u32,
    pub overview: Option<String>,
    pub episodes: Vec<TmdbEpisode>,
}
