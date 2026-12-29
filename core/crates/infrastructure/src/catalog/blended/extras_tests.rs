use domain::error::SourceError;
use domain::media::{
    MediaDate, MediaDetail, MediaFormat, MediaId, MediaKind, MediaSummary, MediaTitle,
};

use super::test_support::{healthy, ok, rig};
use crate::catalog::title_links::TitleHint;
use crate::http::{HttpRequest, HttpResponse};

#[tokio::test]
async fn a_second_look_asks_nobody_again() {
    let rig = rig(healthy).with_keys();
    let first = rig.extras.story(1, None).await.unwrap().unwrap();
    let asked = rig.http.requests().len();
    let second = rig.extras.story(1, None).await.unwrap().unwrap();
    assert_eq!(first, second);
    assert_eq!(first.episodes.len(), 2);
    assert_eq!(rig.http.requests().len(), asked);
}

#[tokio::test]
async fn two_screens_asking_at_once_share_one_set_of_requests() {
    let rig = rig(healthy).with_keys();
    let (one, two) = tokio::join!(rig.extras.story(1, None), rig.extras.story(1, None));
    assert_eq!(one.unwrap(), two.unwrap());
    assert_eq!(rig.asked("ani.zip"), 1);
}

#[tokio::test]
async fn an_anime_is_found_through_the_shared_mapping() {
    let rig = rig(healthy).with_keys();
    let anime = rig.extras.anime_of(1).await.unwrap().unwrap();
    assert_eq!(anime.score, Some(8.42));
    assert_eq!(rig.asked("/v2/anime/30230"), 1);
}

#[tokio::test]
async fn a_title_without_any_link_has_no_story_and_no_anime() {
    fn unknown(request: &HttpRequest) -> HttpResponse {
        if request.url.contains("ani.zip") {
            return ok(r#"{"mappings":{"type":"TV"},"episodes":{}}"#);
        }
        healthy(request)
    }
    let rig = rig(unknown).with_keys();
    assert_eq!(rig.extras.story(1, None).await, Ok(None));
    assert_eq!(rig.extras.anime_of(1).await, Ok(None));
    assert_eq!(rig.asked("themoviedb.org"), 0);
}

#[tokio::test]
async fn a_changed_mapping_is_an_error_and_is_not_remembered() {
    let rig = rig(|_| ok("[]")).with_keys();
    for _ in 0..2 {
        let answer = rig.extras.story(1, None).await;
        assert!(matches!(answer, Err(SourceError::MarkupChanged(_))));
    }
    assert_eq!(rig.asked("ani.zip"), 2);
}

fn new_title() -> TitleHint {
    let mut summary = MediaSummary::new(
        MediaId::new(1).unwrap(),
        MediaKind::Anime,
        MediaTitle::new("Game of Thrones"),
    );
    summary.format = Some(MediaFormat::Tv);
    let mut detail = MediaDetail::new(summary);
    detail.start_date = MediaDate {
        year: Some(2011),
        month: Some(4),
        day: Some(17),
    };
    TitleHint::of(&detail).unwrap()
}

#[tokio::test]
async fn a_title_nobody_mapped_yet_is_searched_once_and_then_remembered() {
    fn unmapped(request: &HttpRequest) -> HttpResponse {
        match request.url.as_str() {
            url if url.contains("ani.zip") => HttpResponse::new(404, ""),
            url if url.contains("/search/tv") => ok(
                r#"{"results":[{"id":1399,"name":"Game of Thrones","first_air_date":"2011-04-17"}]}"#,
            ),
            _ => healthy(request),
        }
    }
    let rig = rig(unmapped).with_keys();
    assert!(rig.extras.story(1, None).await.is_err());
    let hint = new_title();
    let found = rig.extras.story(1, Some(&hint)).await.unwrap().unwrap();
    assert_eq!(found.episodes[0].title, "Winter Is Coming");
    assert_eq!(found.episodes.len(), 10);
    let again = rig.extras.story(1, None).await.unwrap().unwrap();
    assert_eq!(again, found);
    rig.extras.story(1, Some(&hint)).await.unwrap();
    assert_eq!(rig.asked("/search/tv"), 1);
}
