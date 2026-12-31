use application::ports::AiringCalendar;
use domain::error::SourceError;
use domain::schedule::AirSpan;

use super::test_support::{healthy, ok, rig};
use crate::http::{HttpRequest, HttpResponse};

const DAY: u64 = 86_400;
const NEW_YEAR_EVE: u64 = 20_818 * DAY;

fn two_days() -> AirSpan {
    AirSpan::new(NEW_YEAR_EVE, NEW_YEAR_EVE + 2 * DAY).unwrap()
}

fn show(request: &HttpRequest) -> HttpResponse {
    let url = request.url.as_str();
    if url.contains("/discover/tv") {
        ok(
            r#"{"page":1,"total_pages":1,"results":[{"id":1,"name":"Drama","poster_path":"/a.jpg"}]}"#,
        )
    } else if url.contains("/discover/movie") && url.ends_with("page=1") {
        ok(
            r#"{"page":1,"total_pages":2,"results":[{"id":5,"title":"Film","poster_path":"/f.jpg","release_date":"2027-01-01"}]}"#,
        )
    } else if url.contains("/discover/movie") {
        ok(r#"{"page":2,"total_pages":2,"results":[]}"#)
    } else if url.contains("/3/tv/1?") {
        ok(
            r#"{"next_episode_to_air":{"air_date":"2027-01-01","season_number":2,"episode_number":5,"name":"Pulang"}}"#,
        )
    } else {
        healthy(request)
    }
}

#[tokio::test]
async fn shows_get_their_episode_only_on_the_day_it_airs() {
    let rig = rig(show).with_keys();
    let found = rig.extras.airings(two_days()).await.unwrap();
    assert_eq!(found.len(), 3);
    assert_eq!(found[0].episode, None);
    assert_eq!((found[1].season, found[1].episode), (Some(2), Some(5)));
    assert_eq!(found[1].episode_name.as_deref(), Some("Pulang"));
    assert_eq!(found[2].title, "Film");
}

#[tokio::test]
async fn a_second_look_at_the_schedule_asks_nobody() {
    let rig = rig(show).with_keys();
    let first = rig.extras.airings(two_days()).await;
    let asked = rig.http.requests().len();
    assert_eq!(rig.extras.airings(two_days()).await, first);
    assert_eq!(rig.http.requests().len(), asked);
    assert_eq!(rig.asked("/3/tv/1?"), 1);
}

#[tokio::test]
async fn films_stay_when_the_shows_fail() {
    fn only_films(request: &HttpRequest) -> HttpResponse {
        if request.url.contains("/discover/tv") {
            return HttpResponse::new(500, "");
        }
        show(request)
    }
    let rig = rig(only_films).with_keys();
    let found = rig.extras.airings(two_days()).await.unwrap();
    assert_eq!(found.len(), 1);
}

#[tokio::test]
async fn the_calendar_fails_when_nothing_answers() {
    let rig = rig(|_| HttpResponse::new(500, "")).with_keys();
    let answer = rig.extras.airings(two_days()).await;
    assert!(matches!(answer, Err(SourceError::Unavailable(_))));
}

#[tokio::test]
async fn without_a_key_the_calendar_is_empty_and_silent() {
    let rig = rig(show);
    assert_eq!(rig.extras.airings(two_days()).await, Ok(Vec::new()));
    assert!(rig.http.requests().is_empty());
}
