use domain::film::{FilmCard, FilmDetail, FilmRef, FilmSeason};
use serde::Deserialize;

use super::credits::{RawCredits, cast_of};
use super::facts::{RawFacts, map_facts};
use super::genres::genre_names;
use super::links::{RawLinks, links_of};
use super::listing::{RawPage, map_page, poster_hd_url, poster_url, score_of, wide_url, year_of};
use crate::catalog::tmdb::schema::RawVideos;
use crate::catalog::tmdb::title::{pick_trailer, written};
use crate::catalog::tmdb::url::backdrop_url;

#[derive(Debug, Deserialize)]
pub struct RawDetail {
    #[serde(alias = "name")]
    pub title: Option<String>,
    #[serde(alias = "original_name")]
    pub original_title: Option<String>,
    pub original_language: Option<String>,
    pub overview: Option<String>,
    pub poster_path: Option<String>,
    pub backdrop_path: Option<String>,
    #[serde(alias = "first_air_date")]
    pub release_date: Option<String>,
    pub vote_average: Option<f32>,
    pub runtime: Option<u32>,
    #[serde(default)]
    pub genres: Vec<RawGenre>,
    #[serde(default)]
    pub seasons: Vec<RawFilmSeason>,
    pub videos: Option<RawVideos>,
    #[serde(alias = "aggregate_credits")]
    pub credits: Option<RawCredits>,
    pub recommendations: Option<RawPage>,
    pub last_episode_to_air: Option<RawLength>,
    #[serde(flatten)]
    pub links: RawLinks,
}

#[derive(Debug, Deserialize)]
pub struct RawLength {
    pub runtime: Option<u32>,
}

#[derive(Debug, Deserialize)]
pub struct RawGenre {
    #[serde(default)]
    pub id: u32,
    pub name: String,
}

#[derive(Debug, Deserialize)]
pub struct RawFilmSeason {
    pub season_number: u32,
    pub name: Option<String>,
    #[serde(default)]
    pub episode_count: u32,
    pub poster_path: Option<String>,
    pub air_date: Option<String>,
}

fn seasons_of(raw: Vec<RawFilmSeason>) -> Vec<FilmSeason> {
    raw.into_iter()
        .filter(|season| season.season_number > 0 && season.episode_count > 0)
        .map(|season| FilmSeason {
            number: season.season_number,
            name: written(season.name)
                .unwrap_or_else(|| format!("Season {}", season.season_number)),
            episode_count: season.episode_count,
            poster_url: poster_url(season.poster_path.as_deref()),
            year: year_of(season.air_date.as_deref()),
        })
        .collect()
}

pub fn map_detail(raw: RawDetail, facts: RawFacts, reference: FilmRef) -> Option<FilmDetail> {
    let title = written(raw.title)?;
    let mut card = FilmCard::new(reference, title.clone());
    card.poster_url = poster_url(raw.poster_path.as_deref());
    card.poster_hd_url = poster_hd_url(raw.poster_path.as_deref());
    card.backdrop_url = wide_url(raw.backdrop_path.as_deref());
    card.year = year_of(raw.release_date.as_deref());
    card.score = score_of(raw.vote_average);
    let mut detail = FilmDetail::new(card);
    detail.original_title = written(raw.original_title).filter(|original| *original != title);
    detail.backdrop_url = backdrop_url(raw.backdrop_path.as_deref());
    detail.overview = written(raw.overview).unwrap_or_default();
    detail.genres = genres_of(raw.genres);
    detail.minutes = raw
        .runtime
        .or_else(|| raw.last_episode_to_air?.runtime)
        .filter(|minutes| *minutes > 0);
    detail.trailer = raw.videos.and_then(|videos| pick_trailer(videos.results));
    detail.seasons = seasons_of(raw.seasons);
    detail.links = links_of(raw.links);
    let credits = raw.credits.unwrap_or_default();
    detail.cast = cast_of(credits.cast);
    detail.facts = map_facts(facts, credits.crew);
    detail.related = raw
        .recommendations
        .map(|page| map_page(page, reference.kind).cards)
        .unwrap_or_default();
    Some(detail)
}

fn genres_of(raw: Vec<RawGenre>) -> Vec<String> {
    let mut names: Vec<String> = Vec::new();
    for genre in raw {
        let known = genre_names(&[genre.id]);
        let found = if known.is_empty() {
            vec![genre.name]
        } else {
            known
        };
        for name in found {
            if !names.contains(&name) {
                names.push(name);
            }
        }
    }
    names
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str, reference: FilmRef) -> Option<FilmDetail> {
        map_detail(
            serde_json::from_str(json).unwrap(),
            serde_json::from_str(json).unwrap(),
            reference,
        )
    }

    #[test]
    fn a_movie_keeps_its_length_genres_and_trailer() {
        let film = read(&fixtures::tmdb("film.json"), FilmRef::movie(693_134)).unwrap();
        assert_eq!(film.card.title, "Dune: Bagian Dua");
        assert_eq!(film.original_title.as_deref(), Some("Dune: Part Two"));
        assert_eq!(film.minutes, Some(167));
        assert_eq!(film.genres, vec!["Sci-Fi", "Adventure"]);
        assert_eq!(film.trailer.unwrap().video_id, "uji-trailer");
        assert!(film.seasons.is_empty());
        assert_eq!(film.facts.makers, vec!["Denis Villeneuve"]);
        assert_eq!(film.facts.age_rating.as_deref(), Some("PG-13"));
        assert_eq!(film.cast[0].character.as_deref(), Some("Paul Atreides"));
        assert_eq!(film.related[0].title, "Dune");
    }

    #[test]
    fn a_series_lists_its_regular_seasons() {
        let show = read(&fixtures::tmdb("show.json"), FilmRef::series(1399)).unwrap();
        assert_eq!(show.seasons.len(), 8);
        assert_eq!(show.seasons[0].number, 1);
        assert_eq!(show.seasons[0].episode_count, 10);
        assert_eq!(show.seasons[0].year, Some(2011));
        assert!(show.seasons[0].poster_url.is_some());
        assert_eq!(show.minutes, Some(80));
    }

    #[test]
    fn a_film_without_a_title_is_not_shown() {
        assert!(read(r#"{"title":" "}"#, FilmRef::movie(1)).is_none());
    }
}
