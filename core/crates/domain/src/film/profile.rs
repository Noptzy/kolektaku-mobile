use super::FilmCard;
use crate::media::{ExternalLink, ProfileFact};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmMakerKind {
    Person,
    Studio,
    Network,
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmWork {
    pub card: FilmCard,
    pub part: Option<String>,
    pub job: Option<String>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmProfile {
    pub id: u64,
    pub name: String,
    pub image_url: Option<String>,
    pub about: String,
    pub facts: Vec<ProfileFact>,
    pub links: Vec<ExternalLink>,
    pub works: Vec<FilmWork>,
}
