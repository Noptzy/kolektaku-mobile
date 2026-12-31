use super::TmdbRef;

pub const INDONESIAN: &str = "id-ID";
pub const ENGLISH: &str = "en-US";
const IMAGES: &str = "https://image.tmdb.org/t/p";
const STILL_SIZE: &str = "w300";
const BACKDROP_SIZE: &str = "w1280";
const IMAGE_LANGUAGES: &str = "en,null,ja,id";

fn place(target: TmdbRef) -> (&'static str, u64) {
    match target {
        TmdbRef::Movie(id) => ("movie", id),
        TmdbRef::Show(id) => ("tv", id),
    }
}

pub fn title_url(base: &str, target: TmdbRef) -> String {
    let (folder, id) = place(target);
    format!(
        "{base}/3/{folder}/{id}?language={INDONESIAN}\
         &append_to_response=videos,watch/providers&include_video_language=id,en,ja"
    )
}

pub fn images_url(base: &str, target: TmdbRef) -> String {
    let (folder, id) = place(target);
    format!("{base}/3/{folder}/{id}/images?include_image_language={IMAGE_LANGUAGES}")
}

pub fn season_url(base: &str, show: u64, season: u32, language: &str) -> String {
    format!("{base}/3/tv/{show}/season/{season}?language={language}")
}

pub fn find_by_tvdb_url(base: &str, tvdb: u64) -> String {
    format!("{base}/3/find/{tvdb}?external_source=tvdb_id")
}

pub fn find_by_imdb_url(base: &str, imdb: &str) -> String {
    format!("{base}/3/find/{imdb}?external_source=imdb_id")
}

pub fn search_url(base: &str, movie: bool, query: &str, year: u16) -> String {
    let (folder, year_field) = if movie {
        ("movie", "year")
    } else {
        ("tv", "first_air_date_year")
    };
    let fields = url::form_urlencoded::Serializer::new(String::new())
        .append_pair("query", query)
        .append_pair(year_field, &year.to_string())
        .append_pair("language", ENGLISH)
        .finish();
    format!("{base}/3/search/{folder}?{fields}")
}

pub fn key_check_url(base: &str) -> String {
    format!("{base}/3/authentication")
}

pub fn image_url(size: &str, path: Option<&str>) -> Option<String> {
    let path = path?.trim();
    (path.starts_with('/') && path.len() > 1).then(|| format!("{IMAGES}/{size}{path}"))
}

pub fn still_url(path: Option<&str>) -> Option<String> {
    image_url(STILL_SIZE, path)
}

pub fn backdrop_url(path: Option<&str>) -> Option<String> {
    image_url(BACKDROP_SIZE, path)
}

#[cfg(test)]
mod tests {
    use super::*;

    const BASE: &str = "https://api.themoviedb.org";

    #[test]
    fn titles_ask_for_indonesian_with_videos_and_providers_in_one_request() {
        let show = title_url(BASE, TmdbRef::Show(209_867));
        assert!(show.starts_with("https://api.themoviedb.org/3/tv/209867?language=id-ID"));
        assert!(show.contains("append_to_response=videos,watch/providers"));
        assert!(title_url(BASE, TmdbRef::Movie(372_058)).contains("/3/movie/372058?"));
        assert_eq!(
            images_url(BASE, TmdbRef::Movie(7)),
            "https://api.themoviedb.org/3/movie/7/images?include_image_language=en,null,ja,id"
        );
    }

    #[test]
    fn seasons_lookups_and_the_key_check_have_their_own_address() {
        assert_eq!(
            season_url(BASE, 7, 2, ENGLISH),
            "https://api.themoviedb.org/3/tv/7/season/2?language=en-US"
        );
        assert!(find_by_tvdb_url(BASE, 424_536).ends_with("/424536?external_source=tvdb_id"));
        assert!(find_by_imdb_url(BASE, "tt1").ends_with("/tt1?external_source=imdb_id"));
        assert!(key_check_url(BASE).ends_with("/3/authentication"));
    }

    #[test]
    fn a_search_carries_the_encoded_title_and_its_year() {
        assert_eq!(
            search_url(BASE, false, "A & B", 2026),
            "https://api.themoviedb.org/3/search/tv?query=A+%26+B\
             &first_air_date_year=2026&language=en-US"
        );
        assert!(search_url(BASE, true, "A", 2016).contains("/search/movie?query=A&year=2016"));
    }

    #[test]
    fn pictures_need_a_real_path() {
        assert_eq!(
            still_url(Some("/a.jpg")).as_deref(),
            Some("https://image.tmdb.org/t/p/w300/a.jpg")
        );
        assert_eq!(
            backdrop_url(Some("/b.jpg")).as_deref(),
            Some("https://image.tmdb.org/t/p/w1280/b.jpg")
        );
        assert_eq!(still_url(None), None);
        assert_eq!(still_url(Some("")), None);
        assert_eq!(still_url(Some("evil.test/a.jpg")), None);
    }
}
