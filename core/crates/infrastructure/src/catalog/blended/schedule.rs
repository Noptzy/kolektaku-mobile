use std::sync::Arc;
use std::time::Duration;

use application::ports::{AiringCalendar, BoxFuture};
use domain::error::SourceError;
use domain::film::{FilmKind, FilmRef};
use domain::media::TitleTarget;
use domain::schedule::{AirSpan, ScheduledTitle};
use tokio::task::JoinHandle;
use tokio::time::{Instant, timeout_at};

use super::extras::{CatalogExtras, HOUR_SECS};
use crate::catalog::memory::CatalogMemory;
use crate::catalog::tmdb::{ShowEpisode, TmdbClient};

const KEEP_SECS: u64 = 6 * HOUR_SECS;
const PREMIERE_PAGES: u32 = 2;
const NUMBERS_WAIT: Duration = Duration::from_secs(5);
const DAY_SECS: u64 = 86_400;

type Found = Result<Vec<ScheduledTitle>, SourceError>;

async fn shows_of_day(tmdb: Arc<TmdbClient>, memory: CatalogMemory, day: i64) -> Found {
    let key = format!("tmdb-shows-on:named:{day}");
    memory.recall(&key, |_| KEEP_SECS, tmdb.shows_on(day)).await
}

async fn premieres_of(
    tmdb: Arc<TmdbClient>,
    memory: CatalogMemory,
    (first, last): (i64, i64),
    page: u32,
) -> Found {
    let key = format!("tmdb-premieres:named:{first}:{last}:{page}");
    let fetch = tmdb.premieres(first, last, page);
    memory.recall(&key, |_| KEEP_SECS, fetch).await
}

async fn episodes_near_now(
    tmdb: Arc<TmdbClient>,
    memory: CatalogMemory,
    series: u64,
) -> Option<Vec<ShowEpisode>> {
    let key = format!("tmdb-near:named:{series}");
    let fetch = tmdb.nearest_episodes(series);
    memory.recall(&key, |_| KEEP_SECS, fetch).await.ok()
}

async fn gathered(asked: Vec<JoinHandle<Found>>) -> Found {
    let mut found = Vec::new();
    let mut answered = false;
    let mut first_error = None;
    for pending in asked {
        match pending.await {
            Ok(Ok(titles)) => {
                answered = true;
                found.extend(titles);
            }
            Ok(Err(error)) => first_error = first_error.or(Some(error)),
            Err(_) => {}
        }
    }
    match first_error {
        Some(error) if !answered => Err(error),
        _ => Ok(found),
    }
}

fn series_id(title: &ScheduledTitle) -> Option<u64> {
    match title.target {
        TitleTarget::Film(FilmRef {
            kind: FilmKind::Series,
            id,
        }) => Some(id),
        _ => None,
    }
}

fn add_number(title: &mut ScheduledTitle, near: &[ShowEpisode]) {
    let day = (title.at_secs / DAY_SECS) as i64;
    if let Some(episode) = near.iter().find(|episode| episode.day == day) {
        title.season = Some(episode.season);
        title.episode = Some(episode.number);
        title.episode_name.clone_from(&episode.name);
    }
}

impl CatalogExtras {
    async fn numbered(&self, mut titles: Vec<ScheduledTitle>) -> Vec<ScheduledTitle> {
        let mut asked: Vec<(u64, JoinHandle<Option<Vec<ShowEpisode>>>)> = Vec::new();
        for id in titles.iter().filter_map(series_id) {
            if asked.iter().all(|(known, _)| *known != id) {
                let near = episodes_near_now(self.tmdb.clone(), self.memory.clone(), id);
                asked.push((id, tokio::spawn(near)));
            }
        }
        let deadline = Instant::now() + NUMBERS_WAIT;
        for (id, pending) in asked {
            let Ok(Ok(Some(near))) = timeout_at(deadline, pending).await else {
                continue;
            };
            let same_show = titles.iter_mut().filter(|one| series_id(one) == Some(id));
            same_show.for_each(|title| add_number(title, &near));
        }
        titles
    }

    async fn film_schedule(&self, span: AirSpan) -> Found {
        if !self.tmdb.is_on() {
            return Ok(Vec::new());
        }
        let days = span.days();
        let range = (days[0], days[days.len() - 1]);
        let shows = days
            .into_iter()
            .map(|day| tokio::spawn(shows_of_day(self.tmdb.clone(), self.memory.clone(), day)));
        let shows = shows.collect();
        let films = (1..=PREMIERE_PAGES)
            .map(|page| premieres_of(self.tmdb.clone(), self.memory.clone(), range, page))
            .map(tokio::spawn)
            .collect();
        let (shows, films) = tokio::join!(gathered(shows), gathered(films));
        match (shows, films) {
            (Err(error), Err(_)) => Err(error),
            (shows, films) => {
                let mut titles = self.numbered(shows.unwrap_or_default()).await;
                titles.extend(films.unwrap_or_default());
                Ok(titles)
            }
        }
    }
}

impl AiringCalendar for CatalogExtras {
    fn airings(&self, span: AirSpan) -> BoxFuture<'_, Found> {
        Box::pin(self.film_schedule(span))
    }
}
