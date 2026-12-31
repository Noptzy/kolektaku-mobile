use domain::film::{FilmKind, FilmRef, FilmShelf};

use crate::catalog::tmdb::url::{ENGLISH, INDONESIAN};

const NOT_FICTION: &str = "10767,10763,10764,10766";

fn folder(kind: FilmKind) -> &'static str {
    match kind {
        FilmKind::Movie => "movie",
        FilmKind::Series => "tv",
    }
}

pub fn shelf_url(base: &str, kind: FilmKind, shelf: FilmShelf, page: u32) -> String {
    let folder = folder(kind);
    let path = match (shelf, kind) {
        (FilmShelf::Trending, _) => format!("trending/{folder}/week"),
        (FilmShelf::Popular, _) => format!("{folder}/popular"),
        (FilmShelf::TopRated, _) => format!("{folder}/top_rated"),
        (FilmShelf::Newest, FilmKind::Movie) => "movie/now_playing".to_string(),
        (FilmShelf::Newest, FilmKind::Series) => "tv/on_the_air".to_string(),
    };
    format!("{base}/3/{path}?language={INDONESIAN}&page={page}")
}

pub fn film_search_url(base: &str, kind: FilmKind, query: &str, page: u32) -> String {
    let fields = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("query", query)
        .append_pair("include_adult", "false")
        .append_pair("language", INDONESIAN)
        .append_pair("page", &page.to_string())
        .finish();
    format!("{base}/3/search/{}?{fields}", folder(kind))
}

pub fn shows_on_air_url(base: &str, day: &str) -> String {
    format!(
        "{base}/3/discover/tv?air_date.gte={day}&air_date.lte={day}\
         &without_genres={NOT_FICTION}&sort_by=popularity.desc&language={INDONESIAN}&page=1"
    )
}

pub fn premieres_url(base: &str, first: &str, last: &str, page: u32) -> String {
    format!(
        "{base}/3/discover/movie?primary_release_date.gte={first}&primary_release_date.lte={last}\
         &sort_by=popularity.desc&language={INDONESIAN}&page={page}"
    )
}

pub fn show_url(base: &str, series: u64) -> String {
    format!("{base}/3/tv/{series}?language={ENGLISH}")
}

pub fn person_url(base: &str, id: u64, language: &str) -> String {
    format!(
        "{base}/3/person/{id}?language={language}\
         &append_to_response=combined_credits,external_ids"
    )
}

pub fn firm_url(base: &str, network: bool, id: u64) -> String {
    let folder = if network { "network" } else { "company" };
    format!("{base}/3/{folder}/{id}")
}

pub fn firm_works_url(base: &str, kind: FilmKind, network: bool, id: u64) -> String {
    let made_by = if network { "networks" } else { "companies" };
    format!(
        "{base}/3/discover/{}?with_{made_by}={id}&sort_by=popularity.desc\
         &include_adult=false&language={INDONESIAN}&page=1",
        folder(kind)
    )
}

pub fn film_url(base: &str, reference: FilmRef, language: &str) -> String {
    let extras = match reference.kind {
        FilmKind::Movie => "credits,release_dates",
        FilmKind::Series => "aggregate_credits,content_ratings,external_ids",
    };
    format!(
        "{base}/3/{}/{}?language={language}\
         &append_to_response=videos,recommendations,{extras}&include_video_language=id,en",
        folder(reference.kind),
        reference.id
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    const BASE: &str = "https://api.themoviedb.org";

    #[test]
    fn every_shelf_has_its_own_address() {
        let path = |kind, shelf| shelf_url(BASE, kind, shelf, 2);
        assert_eq!(
            path(FilmKind::Movie, FilmShelf::Trending),
            "https://api.themoviedb.org/3/trending/movie/week?language=id-ID&page=2"
        );
        assert!(path(FilmKind::Series, FilmShelf::Popular).contains("/3/tv/popular?"));
        assert!(path(FilmKind::Series, FilmShelf::TopRated).contains("/3/tv/top_rated?"));
        assert!(path(FilmKind::Movie, FilmShelf::Newest).contains("/3/movie/now_playing?"));
        assert!(path(FilmKind::Series, FilmShelf::Newest).contains("/3/tv/on_the_air?"));
    }

    #[test]
    fn a_search_is_encoded_and_never_asks_for_adult_titles() {
        let url = film_search_url(BASE, FilmKind::Movie, "tom & jerry", 1);
        assert!(url.contains("/3/search/movie?query=tom+%26+jerry"));
        assert!(url.contains("include_adult=false"));
    }

    #[test]
    fn a_film_is_asked_with_everything_its_page_shows() {
        let url = film_url(BASE, FilmRef::series(1396), "en-US");
        assert!(url.contains("/3/tv/1396?language=en-US&append_to_response=videos"));
        assert!(url.contains("recommendations,aggregate_credits,content_ratings"));
        assert!(film_url(BASE, FilmRef::movie(1), "id-ID").contains("credits,release_dates"));
    }
}
