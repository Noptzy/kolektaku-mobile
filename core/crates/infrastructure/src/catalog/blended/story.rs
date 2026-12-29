use domain::media::{EpisodeInfo, ExternalLink, Trailer};

use crate::catalog::day::since_epoch;
use crate::catalog::title_links::{Airing, AlignedEpisode, align};
use crate::catalog::tmdb::{TmdbSeason, TmdbTitle};

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Story {
    pub overview: Option<String>,
    pub backdrop_url: Option<String>,
    pub trailer: Option<Trailer>,
    pub providers: Vec<ExternalLink>,
    pub episodes: Vec<EpisodeInfo>,
}

fn episode_of(aligned: &AlignedEpisode) -> Option<EpisodeInfo> {
    let title = aligned.episode.title.clone().unwrap_or_default();
    let thumbnail_url = aligned.episode.still_url.clone();
    if title.is_empty() && thumbnail_url.is_none() {
        return None;
    }
    let mut info = EpisodeInfo::new(f64::from(aligned.number), title);
    info.thumbnail_url = thumbnail_url;
    info.overview = aligned.episode.overview.clone();
    info.minutes = aligned.episode.minutes;
    info.air_day = aligned.episode.day.map(since_epoch);
    info.score = aligned.episode.score;
    Some(info)
}

pub fn movie_story(title: TmdbTitle) -> Story {
    Story {
        overview: title.overview,
        backdrop_url: title.backdrop_url,
        trailer: title.trailer,
        providers: title.providers,
        episodes: Vec::new(),
    }
}

pub fn own_airings(season: &TmdbSeason) -> Vec<Airing> {
    let dated = season.episodes.iter().filter_map(|episode| {
        Some(Airing {
            number: episode.number,
            day: episode.day?,
        })
    });
    dated.collect()
}

pub fn show_story(title: TmdbTitle, seasons: &[TmdbSeason], airings: &[Airing]) -> Option<Story> {
    let aligned = align(airings, seasons);
    let first = aligned.first()?;
    let opens = first.number == airings.first()?.number && first.episode.number == 1;
    let whole = opens && first.season.number == 1;
    let overview = match (whole, opens) {
        (true, _) => title.overview,
        (false, true) => first.season.overview.clone(),
        (false, false) => None,
    };
    Some(Story {
        overview,
        backdrop_url: title.backdrop_url.filter(|_| whole),
        trailer: title.trailer.filter(|_| whole),
        providers: title.providers,
        episodes: aligned.iter().filter_map(episode_of).collect(),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::catalog::tmdb::TmdbEpisode;

    fn season(number: u32, days: &[i64]) -> TmdbSeason {
        TmdbSeason {
            number,
            overview: Some(format!("Musim {number}")),
            episodes: days
                .iter()
                .zip(1..)
                .map(|(day, number)| TmdbEpisode {
                    number,
                    day: Some(*day),
                    title: Some(format!("Judul {number}")),
                    still_url: Some(format!("https://img.test/{number}.jpg")),
                    overview: Some(format!("Isi {number}")),
                    minutes: Some(24),
                    score: Some(8.5),
                })
                .collect(),
        }
    }

    fn title() -> TmdbTitle {
        TmdbTitle {
            overview: Some("Seluruh cerita".into()),
            backdrop_url: Some("https://img.test/b.jpg".into()),
            ..TmdbTitle::default()
        }
    }

    fn airings(days: &[i64]) -> Vec<Airing> {
        days.iter()
            .zip(1..)
            .map(|(day, number)| Airing { number, day: *day })
            .collect()
    }

    #[test]
    fn the_first_season_tells_the_whole_story() {
        let story = show_story(title(), &[season(1, &[10, 17])], &airings(&[10, 17])).unwrap();
        assert_eq!(story.overview.as_deref(), Some("Seluruh cerita"));
        assert!(story.backdrop_url.is_some());
        assert_eq!(story.episodes[1].title, "Judul 2");
        assert_eq!(
            story.episodes[1].thumbnail_url.as_deref(),
            Some("https://img.test/2.jpg")
        );
        assert_eq!(story.episodes[1].overview.as_deref(), Some("Isi 2"));
        assert_eq!(story.episodes[1].minutes, Some(24));
        assert_eq!(story.episodes[1].score, Some(8.5));
    }

    #[test]
    fn a_later_season_uses_its_own_text_and_not_the_picture_of_the_show() {
        let story = show_story(title(), &[season(2, &[90, 97])], &airings(&[90, 97])).unwrap();
        assert_eq!(story.overview.as_deref(), Some("Musim 2"));
        assert_eq!(story.backdrop_url, None);
        assert_eq!(story.episodes.len(), 2);
    }

    #[test]
    fn a_run_from_the_middle_of_a_season_borrows_no_text() {
        let story = show_story(title(), &[season(1, &[10, 17, 90])], &airings(&[90])).unwrap();
        assert_eq!(story.overview, None);
        assert_eq!(story.episodes[0].title, "Judul 3");
        assert_eq!(story.episodes[0].number, 1.0);
    }

    #[test]
    fn a_show_whose_dates_do_not_fit_is_not_told() {
        assert_eq!(
            show_story(title(), &[season(1, &[10])], &airings(&[500])),
            None
        );
        assert_eq!(show_story(title(), &[], &[]), None);
    }

    #[test]
    fn an_episode_without_title_and_picture_is_left_to_the_other_sources() {
        let mut bare = season(1, &[10]);
        bare.episodes[0].title = None;
        bare.episodes[0].still_url = None;
        let story = show_story(title(), &[bare], &airings(&[10])).unwrap();
        assert!(story.episodes.is_empty());
    }

    #[test]
    fn a_season_can_be_its_own_calendar() {
        let mut only = season(1, &[10, 17]);
        only.episodes[1].day = None;
        assert_eq!(own_airings(&only), airings(&[10]));
    }

    #[test]
    fn a_movie_has_a_story_but_no_episode_list() {
        let story = movie_story(title());
        assert_eq!(story.overview.as_deref(), Some("Seluruh cerita"));
        assert!(story.episodes.is_empty());
    }
}
