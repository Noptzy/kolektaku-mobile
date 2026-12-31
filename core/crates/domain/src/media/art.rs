use serde::{Deserialize, Serialize};

use super::MediaId;
use crate::film::FilmRef;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TitleTarget {
    Anime(MediaId),
    Film(FilmRef),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TitleLogo {
    pub url: String,
    pub ratio: f32,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct TitleArt {
    pub logo: Option<TitleLogo>,
    pub wides: Vec<String>,
    pub posters: Vec<String>,
}
