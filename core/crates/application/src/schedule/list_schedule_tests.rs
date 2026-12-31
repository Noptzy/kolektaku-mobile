use std::sync::Arc;

use domain::error::SourceError;
use domain::film::FilmRef;
use domain::media::{MediaId, TitleTarget};
use domain::schedule::{AirSpan, ScheduledTitle};

use super::ListSchedule;
use crate::ports::{AiringCalendar, BoxFuture};

type Answer = Result<Vec<ScheduledTitle>, SourceError>;

struct FakeCalendar(Answer);

impl AiringCalendar for FakeCalendar {
    fn airings(&self, _span: AirSpan) -> BoxFuture<'_, Answer> {
        Box::pin(async { self.0.clone() })
    }
}

async fn listed(answers: Vec<Answer>) -> Answer {
    let calendars = answers
        .into_iter()
        .map(|answer| Arc::new(FakeCalendar(answer)) as Arc<dyn AiringCalendar>)
        .collect();
    ListSchedule::new(calendars)
        .execute(AirSpan::new(0, 1_000).unwrap())
        .await
}

fn anime(id: u64, at_secs: u64, episode: u32) -> ScheduledTitle {
    let target = TitleTarget::Anime(MediaId::new(id).unwrap());
    let mut title = ScheduledTitle::new(target, format!("Anime {id}"), at_secs);
    title.timed = true;
    title.episode = Some(episode);
    title
}

fn film(id: u64, at_secs: u64) -> ScheduledTitle {
    ScheduledTitle::new(TitleTarget::Film(FilmRef::movie(id)), "Film", at_secs)
}

fn broken() -> Answer {
    Err(SourceError::Unavailable("mati".into()))
}

#[tokio::test]
async fn every_calendar_is_joined_in_order_of_time() {
    let answer = listed(vec![
        Ok(vec![anime(1, 300, 2), anime(2, 100, 5)]),
        Ok(vec![film(9, 200)]),
    ]);
    let times: Vec<u64> = answer
        .await
        .unwrap()
        .iter()
        .map(|title| title.at_secs)
        .collect();
    assert_eq!(times, vec![100, 200, 300]);
}

#[tokio::test]
async fn twins_are_dropped_and_a_double_episode_becomes_one_card() {
    let found = listed(vec![
        Ok(vec![anime(1, 300, 2), film(9, 300), anime(1, 300, 3)]),
        Ok(vec![anime(1, 300, 2), anime(1, 400, 4)]),
    ])
    .await
    .unwrap();
    assert_eq!(found.len(), 3);
    assert_eq!(
        (found[0].episode, found[0].last_episode),
        (Some(2), Some(3))
    );
    assert_eq!(found[2].episode, Some(4));
}

#[tokio::test]
async fn one_broken_calendar_does_not_hide_the_others() {
    let found = listed(vec![broken(), Ok(vec![film(9, 200)])])
        .await
        .unwrap();
    assert_eq!(found.len(), 1);
}

#[tokio::test]
async fn the_schedule_fails_only_when_every_calendar_does() {
    assert_eq!(listed(vec![broken(), broken()]).await, broken());
    assert_eq!(listed(vec![broken(), Ok(Vec::new())]).await, Ok(Vec::new()));
}
