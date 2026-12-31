use domain::media::TitleTarget;
use domain::schedule::ScheduledTitle;

use super::films::FilmRefDto;
use super::media::tag;

#[derive(Debug, Clone, PartialEq)]
pub struct ScheduledTitleDto {
    pub anime: Option<u64>,
    pub film: Option<FilmRefDto>,
    pub title: String,
    pub title_english: Option<String>,
    pub cover_url: Option<String>,
    pub wide_url: Option<String>,
    pub synopsis: Option<String>,
    pub genres: Vec<String>,
    pub format: Option<String>,
    pub score: Option<f32>,
    pub at_secs: i64,
    pub timed: bool,
    pub season: Option<u32>,
    pub episode: Option<u32>,
    pub last_episode: Option<u32>,
    pub episode_name: Option<String>,
}

impl From<ScheduledTitle> for ScheduledTitleDto {
    fn from(title: ScheduledTitle) -> Self {
        let (anime, film) = match title.target {
            TitleTarget::Anime(id) => (Some(id.get()), None),
            TitleTarget::Film(film) => (None, Some(film.into())),
        };
        Self {
            anime,
            film,
            title: title.title,
            title_english: title.title_english,
            cover_url: title.cover_url,
            wide_url: title.wide_url,
            synopsis: title.synopsis,
            genres: title.genres,
            format: title.format.as_ref().map(tag),
            score: title.score,
            at_secs: i64::try_from(title.at_secs).unwrap_or(i64::MAX),
            timed: title.timed,
            season: title.season,
            episode: title.episode,
            last_episode: title.last_episode,
            episode_name: title.episode_name,
        }
    }
}
