use std::sync::Arc;

use application::ports::{AiringCalendar, BoxFuture};
use domain::error::SourceError;
use domain::film::FilmRef;
use domain::media::{MediaFormat, MediaId, TitleTarget};
use domain::schedule::{AirSpan, ScheduledTitle};
use infrastructure::http::HttpResponse;

use super::schedule;
use super::service_support::{Folder, ScriptedHttp, state_with};
use crate::dto::films::FilmKindDto;

struct TwoTitles;

impl AiringCalendar for TwoTitles {
    fn airings(&self, span: AirSpan) -> BoxFuture<'_, Result<Vec<ScheduledTitle>, SourceError>> {
        Box::pin(async move {
            let anime = TitleTarget::Anime(MediaId::new(7).unwrap());
            let mut first = ScheduledTitle::new(anime, "Anime", span.from_secs);
            first.format = Some(MediaFormat::Tv);
            let film = TitleTarget::Film(FilmRef::movie(9));
            Ok(vec![first, ScheduledTitle::new(film, "Film", span.to_secs)])
        })
    }
}

#[tokio::test]
async fn the_schedule_tells_anime_and_films_apart() {
    let folder = Folder::new();
    let http = ScriptedHttp(Ok(HttpResponse::new(200, "{}")));
    let state = state_with(&folder, Vec::new(), http)
        .await
        .with_calendars(vec![Arc::new(TwoTitles)]);
    let found = schedule::list(&state, 100, 200).await.unwrap();
    assert_eq!((found[0].anime, found[0].film), (Some(7), None));
    assert_eq!(found[0].format.as_deref(), Some("TV"));
    assert_eq!(found[1].film.unwrap().kind, FilmKindDto::Movie);
    assert_eq!(found[1].at_secs, 200);
    assert!(schedule::list(&state, 200, 100).await.is_err());
}
