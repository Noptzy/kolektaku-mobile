use std::sync::Arc;

use application::ports::FilmPlayer;
use domain::error::SourceError;
use domain::film::{FilmRef, FilmTarget};
use domain::stream::EmbedPlayback;

use super::{BeamcubePlayer, DEFAULTS};
use crate::fixtures;
use crate::http::{FakeHttp, HttpResponse};

fn dune() -> FilmTarget {
    FilmTarget::new(FilmRef::movie(693_134), None).unwrap()
}

async fn open(replies: Vec<HttpResponse>) -> (Result<EmbedPlayback, SourceError>, Vec<String>) {
    let http = Arc::new(FakeHttp::scripted(replies.into_iter().map(Ok).collect()));
    let answer = BeamcubePlayer::new(http.clone(), DEFAULTS.settings())
        .open(dune())
        .await;
    let asked = http.requests().into_iter().map(|one| one.url).collect();
    (answer, asked)
}

fn known(name: &str) -> HttpResponse {
    HttpResponse::new(200, fixtures::beamcube(name))
}

#[tokio::test]
async fn a_film_opens_with_its_page_and_subtitles() {
    let (answer, asked) = open(vec![known("movie.json"), known("subtitles.json")]).await;
    let playback = answer.unwrap();
    assert!(playback.page.html.contains("/embed/movie/693134"));
    assert_eq!(playback.subtitles.len(), 6);
    assert!(asked[1].ends_with("/api/subs?id=tt15239678"));
}

#[tokio::test]
async fn a_film_still_opens_when_its_subtitles_are_gone() {
    let gone = || HttpResponse::new(500, "");
    let (answer, asked) = open(vec![known("movie.json"), gone(), gone(), gone()]).await;
    assert!(answer.unwrap().subtitles.is_empty());
    assert_eq!(asked.len(), 4);
}

#[tokio::test]
async fn a_subtitle_list_that_fails_once_is_asked_again() {
    let hiccup = HttpResponse::new(500, "");
    let (answer, _) = open(vec![known("movie.json"), hiccup, known("subtitles.json")]).await;
    assert_eq!(answer.unwrap().subtitles.len(), 6);
}

#[tokio::test]
async fn a_title_played_by_another_site_is_refused() {
    let (answer, asked) = open(vec![known("elsewhere.json")]).await;
    assert!(matches!(answer, Err(SourceError::NotFound(_))));
    assert_eq!(asked.len(), 1);
}

#[tokio::test]
async fn failures_are_told_apart() {
    let missing = HttpResponse::new(404, fixtures::beamcube("missing.json"));
    assert!(matches!(
        open(vec![missing]).await.0,
        Err(SourceError::NotFound(_))
    ));
    assert!(matches!(
        open(vec![HttpResponse::new(503, "")]).await.0,
        Err(SourceError::Unavailable(_))
    ));
    assert!(matches!(
        open(vec![HttpResponse::new(200, "<html>")]).await.0,
        Err(SourceError::MarkupChanged(_))
    ));
}

#[tokio::test]
async fn a_switched_off_player_asks_nothing() {
    let http = Arc::new(FakeHttp::always(known("movie.json")));
    let mut settings = DEFAULTS.settings();
    settings.enabled = false;
    let answer = BeamcubePlayer::new(http.clone(), settings)
        .open(dune())
        .await;
    assert!(matches!(answer, Err(SourceError::Unavailable(_))));
    assert!(http.requests().is_empty());
}

#[tokio::test]
async fn subtitles_can_be_asked_for_without_opening_the_player() {
    let script = |second| {
        Arc::new(FakeHttp::scripted(vec![
            Ok(known("movie.json")),
            Ok(second),
        ]))
    };
    let http = script(known("subtitles.json"));
    let player = BeamcubePlayer::new(http.clone(), DEFAULTS.settings());
    assert_eq!(player.subtitles(dune()).await.len(), 6);
    let mut settings = DEFAULTS.settings();
    settings.enabled = false;
    let off = BeamcubePlayer::new(http, settings);
    assert!(off.subtitles(dune()).await.is_empty());
}
