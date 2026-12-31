use domain::film::{FilmCard, FilmKind, FilmPage, FilmRef};
use serde::Deserialize;

use super::genres::genre_names;
use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::image_url;

const POSTER_SIZE: &str = "w342";
const POSTER_HD_SIZE: &str = "w780";
const WIDE_SIZE: &str = "w780";
const ANIMATION: u32 = 16;
const JAPANESE: &str = "ja";

#[derive(Debug, Deserialize)]
pub struct RawPage {
    pub page: u32,
    pub results: Vec<RawFilm>,
    pub total_pages: u32,
}

#[derive(Debug, Deserialize)]
pub struct RawFilm {
    pub id: u64,
    #[serde(alias = "name")]
    pub title: Option<String>,
    #[serde(alias = "original_name")]
    pub original_title: Option<String>,
    pub overview: Option<String>,
    pub poster_path: Option<String>,
    pub backdrop_path: Option<String>,
    #[serde(alias = "first_air_date")]
    pub release_date: Option<String>,
    pub vote_average: Option<f32>,
    pub original_language: Option<String>,
    #[serde(default)]
    pub genre_ids: Vec<u32>,
    #[serde(default)]
    pub adult: bool,
}

pub fn year_of(date: Option<&str>) -> Option<u16> {
    date?.get(..4)?.parse().ok()
}

pub fn score_of(average: Option<f32>) -> Option<f32> {
    average.filter(|score| *score > 0.0)
}

pub fn poster_url(path: Option<&str>) -> Option<String> {
    image_url(POSTER_SIZE, path)
}

pub fn poster_hd_url(path: Option<&str>) -> Option<String> {
    image_url(POSTER_HD_SIZE, path)
}

pub fn wide_url(path: Option<&str>) -> Option<String> {
    image_url(WIDE_SIZE, path)
}

impl RawFilm {
    pub fn is_anime(&self) -> bool {
        self.original_language.as_deref() == Some(JAPANESE) && self.genre_ids.contains(&ANIMATION)
    }

    pub fn into_card(self, kind: FilmKind) -> Option<FilmCard> {
        if self.adult || self.is_anime() {
            return None;
        }
        let reference = FilmRef { kind, id: self.id };
        let mut card = FilmCard::new(reference, written(self.title)?);
        card.poster_url = poster_url(self.poster_path.as_deref());
        card.poster_hd_url = poster_hd_url(self.poster_path.as_deref());
        card.backdrop_url = wide_url(self.backdrop_path.as_deref());
        card.overview = written(self.overview);
        card.genres = genre_names(&self.genre_ids);
        card.year = year_of(self.release_date.as_deref());
        card.score = score_of(self.vote_average);
        Some(card)
    }
}

pub fn map_page(raw: RawPage, kind: FilmKind) -> FilmPage {
    FilmPage {
        has_next: raw.page < raw.total_pages,
        cards: raw
            .results
            .into_iter()
            .filter_map(|film| film.into_card(kind))
            .collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str, kind: FilmKind) -> FilmPage {
        map_page(serde_json::from_str(json).unwrap(), kind)
    }

    #[test]
    fn movies_become_cards_without_adult_titles_or_anime() {
        let page = read(&fixtures::tmdb("films.json"), FilmKind::Movie);
        assert!(page.has_next);
        assert_eq!(page.cards.len(), 1);
        let card = &page.cards[0];
        assert_eq!(card.reference, FilmRef::movie(693_134));
        assert_eq!(card.year, Some(2024));
        assert_eq!(card.score, Some(8.1));
        assert_eq!(
            card.poster_url.as_deref(),
            Some("https://image.tmdb.org/t/p/w342/dune.jpg")
        );
    }

    #[test]
    fn series_use_their_own_field_names() {
        let page = read(
            r#"{"page":1,"total_pages":1,"results":[{"id":1396,"name":"Breaking Bad",
            "backdrop_path":"/wide.jpg","poster_path":"/tall.jpg","overview":"Guru kimia.",
            "genre_ids":[18,80],"first_air_date":"2008-01-20","vote_average":0}]}"#,
            FilmKind::Series,
        );
        assert!(!page.has_next);
        assert_eq!(page.cards[0].reference, FilmRef::series(1396));
        assert_eq!(page.cards[0].title, "Breaking Bad");
        assert_eq!(page.cards[0].score, None);
        assert_eq!(
            page.cards[0].backdrop_url.as_deref(),
            Some("https://image.tmdb.org/t/p/w780/wide.jpg")
        );
        assert!(
            page.cards[0]
                .poster_hd_url
                .as_deref()
                .unwrap()
                .contains("/w780/tall")
        );
        assert_eq!(page.cards[0].overview.as_deref(), Some("Guru kimia."));
        assert_eq!(page.cards[0].genres, ["Drama", "Crime"]);
    }

    #[test]
    fn a_year_needs_a_real_date() {
        assert_eq!(year_of(Some("2024-02-27")), Some(2024));
        assert_eq!(year_of(Some("")), None);
        assert_eq!(year_of(None), None);
    }
}
