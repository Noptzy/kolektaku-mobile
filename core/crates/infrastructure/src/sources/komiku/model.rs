use std::collections::HashMap;

use domain::error::SourceError;
use serde::Deserialize;
use serde::de::DeserializeOwned;

#[derive(Debug, Deserialize)]
pub struct Term {
    pub name: String,
    pub slug: String,
}

#[derive(Debug, Deserialize)]
pub struct Thumbnail {
    #[serde(default)]
    pub variants: HashMap<String, String>,
}

#[derive(Debug, Deserialize)]
pub struct Chapter {
    pub number: f64,
    #[serde(default)]
    pub is_premium: bool,
}

#[derive(Debug, Deserialize)]
pub struct Comic {
    pub slug: String,
    pub title: String,
    pub thumbnail: Option<Thumbnail>,
    #[serde(default)]
    pub genres: Vec<Term>,
    #[serde(rename = "type")]
    pub format: Option<Term>,
    pub latest_chapter: Option<Chapter>,
    #[serde(default)]
    pub age_rating: Option<u8>,
    #[serde(default)]
    pub alt_titles: Option<Vec<String>>,
    pub synopsis: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct Filters {
    pub genres: Vec<Term>,
}

#[derive(Debug, Deserialize)]
pub struct Listing {
    pub items: Vec<Comic>,
    pub per_page: u32,
    pub total: u32,
    pub filters: Option<Filters>,
}

#[derive(Debug, Deserialize)]
pub struct Detail {
    pub comic: Comic,
}

#[derive(Debug, Deserialize)]
pub struct Chapters {
    pub chapters: Vec<Chapter>,
}

#[derive(Debug, Deserialize)]
pub struct Page {
    pub page_number: u32,
    #[serde(default)]
    pub part: u32,
    pub src: String,
}

#[derive(Debug, Deserialize)]
pub struct Pages {
    pub pages: Vec<Page>,
}

pub fn read<T: DeserializeOwned>(body: &str, what: &str) -> Result<T, SourceError> {
    serde_json::from_str(body)
        .map_err(|error| SourceError::MarkupChanged(format!("{what} could not be read: {error}")))
}
