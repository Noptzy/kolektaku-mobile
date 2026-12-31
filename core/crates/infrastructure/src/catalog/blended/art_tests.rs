use application::ports::TitleArtSource;
use domain::film::FilmRef;
use domain::media::{MediaId, TitleArt, TitleTarget};

use super::test_support::{healthy, ok, rig};
use crate::fixtures;
use crate::http::{HttpRequest, HttpResponse};

fn pictured(request: &HttpRequest) -> HttpResponse {
    if request.url.contains("/images?") {
        return ok(fixtures::tmdb("images.json"));
    }
    healthy(request)
}

fn anime() -> TitleTarget {
    TitleTarget::Anime(MediaId::new(1).unwrap())
}

#[tokio::test]
async fn an_anime_finds_its_pictures_through_the_mapping_and_asks_once() {
    let rig = rig(pictured).with_keys();
    let art = rig.extras.art(anime()).await.unwrap();
    assert!(art.logo.is_some());
    assert_eq!(rig.extras.art(anime()).await.unwrap(), art);
    assert_eq!(rig.asked("/3/tv/1399/images?"), 1);
    assert_eq!(rig.asked("ani.zip"), 1);
}

#[tokio::test]
async fn a_film_asks_with_its_own_number() {
    let rig = rig(pictured).with_keys();
    let art = rig.extras.art(TitleTarget::Film(FilmRef::movie(7))).await;
    assert!(art.unwrap().logo.is_some());
    assert_eq!(rig.asked("/3/movie/7/images?"), 1);
    assert_eq!(rig.asked("ani.zip"), 0);
}

const OPEN_PICTURES: &str = r#"{"mappings":{"type":"TV"},"episodes":{},"images":[
{"coverType":"Poster","url":"https://open.test/poster.jpg"},
{"coverType":"Fanart","url":"https://open.test/wide.jpg"},
{"coverType":"Clearlogo","url":"https://open.test/clearlogo/a.png"}]}"#;

fn open_pictures(request: &HttpRequest) -> HttpResponse {
    if request.url.contains("ani.zip") {
        return ok(OPEN_PICTURES);
    }
    pictured(request)
}

#[tokio::test]
async fn without_a_key_an_anime_still_has_its_open_pictures() {
    let rig = rig(open_pictures);
    let art = rig.extras.art(anime()).await.unwrap();
    assert_eq!(art.wides, ["https://open.test/wide.jpg"]);
    assert_eq!(art.posters, ["https://open.test/poster.jpg"]);
    assert!(art.logo.is_some());
    assert_eq!(rig.extras.art(anime()).await.unwrap(), art);
    assert_eq!(rig.asked("ani.zip"), 1);
    assert_eq!(rig.asked("themoviedb.org"), 0);
}

#[tokio::test]
async fn without_a_key_a_film_has_no_pictures_and_nobody_is_asked() {
    let rig = rig(open_pictures);
    let film = TitleTarget::Film(FilmRef::movie(7));
    assert_eq!(rig.extras.art(film).await, Ok(TitleArt::default()));
    assert!(rig.http.requests().is_empty());
}

#[tokio::test]
async fn an_anime_nobody_mapped_falls_back_to_the_open_pictures() {
    let rig = rig(open_pictures).with_keys();
    let art = rig.extras.art(anime()).await.unwrap();
    assert_eq!(art.wides, ["https://open.test/wide.jpg"]);
    assert_eq!(rig.asked("/images?"), 0);
}

#[tokio::test]
async fn a_key_that_fails_still_leaves_the_open_pictures() {
    fn broken(request: &HttpRequest) -> HttpResponse {
        if request.url.contains("themoviedb.org") {
            return HttpResponse::new(500, "");
        }
        open_pictures(request)
    }
    let rig = rig(broken).with_keys();
    let art = rig.extras.art(anime()).await.unwrap();
    assert_eq!(art.posters, ["https://open.test/poster.jpg"]);
}

#[tokio::test]
async fn an_anime_without_any_pictures_stays_empty() {
    let rig = rig(healthy);
    assert_eq!(rig.extras.art(anime()).await, Ok(TitleArt::default()));
}
