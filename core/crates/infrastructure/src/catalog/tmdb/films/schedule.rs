use domain::error::SourceError;
use domain::film::{FilmKind, FilmRef};
use domain::media::TitleTarget;
use domain::schedule::ScheduledTitle;
use serde::{Deserialize, Serialize};

use super::facts::unix_day;
use super::genres::genre_names;
use super::listing::{RawFilm, RawPage, poster_url, score_of, wide_url};
use super::url::{premieres_url, show_url, shows_on_air_url};
use crate::catalog::day::date_of;
use crate::catalog::tmdb::TmdbClient;
use crate::catalog::tmdb::title::written;

const DAY_SECS: i64 = 86_400;
const ANIMATION: u32 = 16;
const CHINESE: &str = "zh";
const MACHINE_NAMES: [&str; 2] = ["Episode ", "Episod "];

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ShowEpisode {
    pub day: i64,
    pub season: u32,
    pub number: u32,
    pub name: Option<String>,
}

#[derive(Debug, Deserialize)]
struct RawShow {
    last_episode_to_air: Option<RawAired>,
    next_episode_to_air: Option<RawAired>,
}

#[derive(Debug, Deserialize)]
struct RawAired {
    air_date: Option<String>,
    season_number: u32,
    episode_number: u32,
    name: Option<String>,
}

fn is_real_name(name: &str) -> bool {
    !MACHINE_NAMES.iter().any(|machine| {
        name.strip_prefix(machine)
            .is_some_and(|rest| rest.trim().parse::<u32>().is_ok())
    })
}

fn aired(raw: RawAired) -> Option<ShowEpisode> {
    Some(ShowEpisode {
        day: unix_day(raw.air_date.as_deref())?,
        season: raw.season_number,
        number: raw.episode_number,
        name: written(raw.name).filter(|name| is_real_name(name)),
    })
}

fn is_on_the_anime_calendar(raw: &RawFilm) -> bool {
    let chinese = raw.original_language.as_deref() == Some(CHINESE);
    raw.is_anime() || (chinese && raw.genre_ids.contains(&ANIMATION))
}

fn due(raw: RawFilm, kind: FilmKind, asked_day: Option<i64>) -> Option<ScheduledTitle> {
    if raw.adult || is_on_the_anime_calendar(&raw) {
        return None;
    }
    let day = asked_day.or_else(|| unix_day(raw.release_date.as_deref()))?;
    let at_secs = u64::try_from(day * DAY_SECS).ok()?;
    let target = TitleTarget::Film(FilmRef { kind, id: raw.id });
    let mut title = ScheduledTitle::new(target, written(raw.title)?, at_secs);
    title.cover_url = poster_url(raw.poster_path.as_deref());
    title.wide_url = wide_url(raw.backdrop_path.as_deref());
    title.synopsis = written(raw.overview);
    title.genres = genre_names(&raw.genre_ids);
    title.score = score_of(raw.vote_average);
    (title.cover_url.is_some() || title.wide_url.is_some()).then_some(title)
}

fn all_due(page: RawPage, kind: FilmKind, day: Option<i64>) -> Vec<ScheduledTitle> {
    let films = page.results.into_iter();
    films.filter_map(|raw| due(raw, kind, day)).collect()
}

impl TmdbClient {
    async fn due_titles(
        &self,
        url: String,
        kind: FilmKind,
        day: Option<i64>,
    ) -> Result<Vec<ScheduledTitle>, SourceError> {
        Ok(all_due(self.named_page(url).await?, kind, day))
    }

    pub async fn shows_on(&self, day: i64) -> Result<Vec<ScheduledTitle>, SourceError> {
        let url = shows_on_air_url(self.base(), &date_of(day));
        self.due_titles(url, FilmKind::Series, Some(day)).await
    }

    pub async fn premieres(
        &self,
        first: i64,
        last: i64,
        page: u32,
    ) -> Result<Vec<ScheduledTitle>, SourceError> {
        let url = premieres_url(self.base(), &date_of(first), &date_of(last), page);
        self.due_titles(url, FilmKind::Movie, None).await
    }

    pub async fn nearest_episodes(&self, series: u64) -> Result<Vec<ShowEpisode>, SourceError> {
        let raw: RawShow = self.read(show_url(self.base(), series)).await?;
        let nearest = [raw.last_episode_to_air, raw.next_episode_to_air];
        Ok(nearest.into_iter().flatten().filter_map(aired).collect())
    }
}
