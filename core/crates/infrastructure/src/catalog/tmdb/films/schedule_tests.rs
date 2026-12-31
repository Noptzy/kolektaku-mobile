use std::sync::Arc;

use domain::film::FilmRef;
use domain::media::TitleTarget;

use super::schedule::ShowEpisode;
use crate::catalog::tmdb::{DEFAULTS, TmdbClient};
use crate::config::{CatalogKeys, CatalogService};
use crate::http::{FakeHttp, HttpResponse};

const NEW_YEAR_EVE: i64 = 20_818;

fn client(body: &'static str) -> (TmdbClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, body)));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Tmdb, Some("kunci-uji"));
    let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
    (client, http)
}

#[tokio::test]
async fn shows_of_a_day_leave_out_talk_shows_news_and_anime() {
    let (tmdb, http) = client(
        r#"{"page":1,"total_pages":1,"results":[
        {"id":1,"name":"Drama","poster_path":"/a.jpg","overview":"Cerita","vote_average":8},
        {"id":2,"name":"Anime","poster_path":"/b.jpg","original_language":"ja","genre_ids":[16]},
        {"id":3,"name":"Donghua","poster_path":"/c.jpg","original_language":"zh","genre_ids":[16]},
        {"id":4,"name":"Tanpa gambar"}]}"#,
    );
    let found = tmdb.shows_on(NEW_YEAR_EVE).await.unwrap();
    assert_eq!(found.len(), 1);
    assert_eq!(found[0].target, TitleTarget::Film(FilmRef::series(1)));
    assert_eq!(found[0].at_secs, 20_818 * 86_400);
    assert!(!found[0].timed);
    assert_eq!(found[0].synopsis.as_deref(), Some("Cerita"));
    let asked = &http.requests()[0].url;
    assert!(asked.contains("air_date.gte=2026-12-31&air_date.lte=2026-12-31"));
    assert!(asked.contains("without_genres=10767,10763,10764,10766"));
}

#[tokio::test]
async fn a_film_stands_on_its_own_release_day() {
    let (tmdb, _) = client(
        r#"{"page":1,"total_pages":1,"results":[
        {"id":5,"title":"Film","backdrop_path":"/a.jpg","release_date":"2027-01-01"},
        {"id":6,"title":"Belum pasti","backdrop_path":"/a.jpg","release_date":""}]}"#,
    );
    let found = tmdb.premieres(NEW_YEAR_EVE, NEW_YEAR_EVE + 1, 1).await;
    let found = found.unwrap();
    assert_eq!(found.len(), 1);
    assert_eq!(found[0].at_secs, 20_819 * 86_400);
    assert!(found[0].wide_url.as_deref().unwrap().contains("/w780/"));
}

#[tokio::test]
async fn the_nearest_episodes_keep_only_names_somebody_wrote() {
    let (tmdb, _) = client(
        r#"{"last_episode_to_air":{"air_date":"2026-12-31","season_number":2,"episode_number":5,"name":"Hubungi Yancy"},
        "next_episode_to_air":{"air_date":"2027-01-07","season_number":2,"episode_number":6,"name":"Episode 6"}}"#,
    );
    let near = tmdb.nearest_episodes(1).await.unwrap();
    let of = |day, number, name: Option<&str>| ShowEpisode {
        day,
        season: 2,
        number,
        name: name.map(str::to_string),
    };
    assert_eq!(
        near,
        vec![
            of(NEW_YEAR_EVE, 5, Some("Hubungi Yancy")),
            of(NEW_YEAR_EVE + 7, 6, None)
        ]
    );
}
