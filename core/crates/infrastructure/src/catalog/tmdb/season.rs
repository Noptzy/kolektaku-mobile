use super::model::{TmdbEpisode, TmdbSeason};
use super::schema::{RawEpisode, RawSeason};
use super::title::written;
use super::url::still_url;
use crate::catalog::day::day_number;
use crate::catalog::mal::is_placeholder;

const FEWEST_VOTES: u32 = 3;

fn score_of(episode: &RawEpisode) -> Option<f64> {
    episode
        .vote_average
        .filter(|score| *score > 0.0 && episode.vote_count >= FEWEST_VOTES)
}

pub fn map_season(raw: RawSeason) -> TmdbSeason {
    TmdbSeason {
        number: raw.season_number,
        overview: written(raw.overview),
        episodes: raw
            .episodes
            .into_iter()
            .map(|episode| TmdbEpisode {
                score: score_of(&episode),
                number: episode.episode_number,
                day: episode.air_date.as_deref().and_then(day_number),
                title: written(episode.name).filter(|name| !is_placeholder(name)),
                still_url: still_url(episode.still_path.as_deref()),
                overview: written(episode.overview),
                minutes: episode.runtime.filter(|minutes| *minutes > 0),
            })
            .collect(),
    }
}

pub fn with_titles_from(mut season: TmdbSeason, other: TmdbSeason) -> TmdbSeason {
    for extra in other.episodes {
        let known = season
            .episodes
            .iter_mut()
            .find(|episode| episode.number == extra.number);
        if let Some(known) = known {
            known.title = known
                .title
                .take()
                .filter(|_| extra.title.is_none())
                .or(extra.title);
            known.still_url = known.still_url.take().or(extra.still_url);
            known.overview = known.overview.take().or(extra.overview);
        }
    }
    season
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str) -> TmdbSeason {
        map_season(serde_json::from_str(json).unwrap())
    }

    #[test]
    fn a_documented_season_gives_titles_dates_and_pictures() {
        let season = read(&fixtures::tmdb("season.json"));
        assert_eq!(season.number, 1);
        assert_eq!(season.episodes.len(), 10);
        let first = &season.episodes[0];
        assert_eq!(first.title.as_deref(), Some("Winter Is Coming"));
        assert_eq!(first.day, day_number("2011-04-17"));
        assert_eq!(
            first.still_url.as_deref(),
            Some("https://image.tmdb.org/t/p/w300/9hGF3WUkBf7cSjMg0cdMDHJkByd.jpg")
        );
    }

    #[test]
    fn names_come_from_the_other_language_and_the_story_stays() {
        let indonesian = read(
            r#"{"season_number":1,"overview":"","episodes":[
            {"episode_number":1,"name":"Episode 1"},{"episode_number":2,"name":"Pulang","overview":"Ia pulang."},
            {"episode_number":3,"name":"Akhir"}]}"#,
        );
        let english = read(
            r#"{"season_number":1,"episodes":[{"episode_number":1,"name":"The Start"},
            {"episode_number":2,"name":"Going Home","overview":"Home."}]}"#,
        );
        let merged = with_titles_from(indonesian, english);
        let titles: Vec<Option<&str>> = merged
            .episodes
            .iter()
            .map(|episode| episode.title.as_deref())
            .collect();
        assert_eq!(
            titles,
            vec![Some("The Start"), Some("Going Home"), Some("Akhir")]
        );
        assert_eq!(merged.episodes[1].overview.as_deref(), Some("Ia pulang."));
        assert_eq!(merged.overview, None);
    }

    #[test]
    fn a_score_needs_a_few_votes_behind_it() {
        let season = read(
            r#"{"season_number":1,"episodes":[
            {"episode_number":1,"vote_average":8.4,"vote_count":3},
            {"episode_number":2,"vote_average":10.0,"vote_count":1},
            {"episode_number":3,"vote_average":0.0,"vote_count":9},
            {"episode_number":4}]}"#,
        );
        let scores: Vec<Option<f64>> = season.episodes.iter().map(|one| one.score).collect();
        assert_eq!(scores, vec![Some(8.4), None, None, None]);
    }

    #[test]
    fn an_empty_season_stays_empty() {
        assert!(
            read(r#"{"season_number":4,"episodes":[]}"#)
                .episodes
                .is_empty()
        );
    }
}
