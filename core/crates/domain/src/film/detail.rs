use super::{CastMember, FilmCard, FilmFacts};
use crate::media::{ExternalLink, Trailer};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmSeason {
    pub number: u32,
    pub name: String,
    pub episode_count: u32,
    pub poster_url: Option<String>,
    pub year: Option<u16>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmEpisode {
    pub number: u32,
    pub title: Option<String>,
    pub thumbnail_url: Option<String>,
    pub air_day: Option<i64>,
    pub overview: Option<String>,
    pub minutes: Option<u32>,
    pub score: Option<f64>,
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmDetail {
    pub card: FilmCard,
    pub original_title: Option<String>,
    pub backdrop_url: Option<String>,
    pub overview: String,
    pub genres: Vec<String>,
    pub minutes: Option<u32>,
    pub trailer: Option<Trailer>,
    pub seasons: Vec<FilmSeason>,
    pub facts: FilmFacts,
    pub cast: Vec<CastMember>,
    pub related: Vec<FilmCard>,
    pub links: Vec<ExternalLink>,
}

impl FilmDetail {
    pub fn new(card: FilmCard) -> Self {
        Self {
            card,
            original_title: None,
            backdrop_url: None,
            overview: String::new(),
            genres: Vec::new(),
            minutes: None,
            trailer: None,
            seasons: Vec::new(),
            facts: FilmFacts::default(),
            cast: Vec::new(),
            related: Vec::new(),
            links: Vec::new(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::FilmRef;

    #[test]
    fn a_new_detail_wraps_its_card() {
        let card = FilmCard::new(FilmRef::series(1396), "Breaking Bad");
        let detail = FilmDetail::new(card.clone());
        assert_eq!(detail.card, card);
        assert!(detail.seasons.is_empty() && detail.overview.is_empty());
    }
}
