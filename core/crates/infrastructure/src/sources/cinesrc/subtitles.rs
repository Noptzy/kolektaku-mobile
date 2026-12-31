use domain::film::FilmTarget;
use domain::stream::{SubtitleTrack, SubtitleVariant};
use serde::Deserialize;
use serde_json::json;

use crate::sources::support::from_a_cinema;

#[derive(Debug, Deserialize)]
struct RawList {
    subtitles: Vec<RawSubtitle>,
}

#[derive(Debug, Default, Deserialize)]
#[serde(rename_all = "camelCase", default)]
struct RawSubtitle {
    url: String,
    language: String,
    display: String,
    forced: bool,
    is_hearing_impaired: bool,
    is_signs_and_songs: bool,
    is_commentary: bool,
    release: Option<String>,
    releases: Option<Vec<String>>,
    source_type: Option<String>,
}

impl RawSubtitle {
    fn is_dialogue(&self) -> bool {
        self.url.starts_with("https://")
            && !(self.forced || self.is_signs_and_songs || self.is_commentary)
    }

    fn is_recorded(&self) -> bool {
        let named = self.releases.iter().flatten();
        named
            .chain(&self.release)
            .chain(&self.source_type)
            .any(|name| from_a_cinema(name))
    }
}

pub fn search_body(target: FilmTarget) -> String {
    let id = target.reference.id.to_string();
    match target.spot {
        Some(spot) => json!({
            "tmdbId": id,
            "season": spot.season.to_string(),
            "episode": spot.episode.to_string(),
            "builtInSubtitles": [],
        }),
        None => json!({ "tmdbId": id, "builtInSubtitles": [] }),
    }
    .to_string()
}

pub fn parse_subtitles(body: &str) -> Vec<SubtitleTrack> {
    let Ok(raw) = serde_json::from_str::<RawList>(body) else {
        return Vec::new();
    };
    let mut known: Vec<RawSubtitle> = raw
        .subtitles
        .into_iter()
        .filter(|one| one.is_dialogue() && !one.is_recorded())
        .collect();
    known.sort_by_key(|one| one.is_hearing_impaired);
    let mut tracks: Vec<SubtitleTrack> = Vec::new();
    for one in known {
        let code = one.language.split('-').next().unwrap_or_default();
        let language = Some(code.to_lowercase()).filter(|code| !code.is_empty());
        if tracks.iter().any(|track| track.language == language) {
            continue;
        }
        tracks.push(SubtitleTrack {
            url: one.url,
            label: one.display.trim().to_string(),
            language,
            variant: SubtitleVariant::Full,
            is_default: false,
        });
    }
    tracks
}

#[cfg(test)]
mod tests {
    use domain::film::{FilmRef, FilmSpot};

    use super::*;

    fn one(url: &str, language: &str, release: &str, more: &str) -> String {
        format!(
            r#"{{"url":"{url}","language":"{language}","display":"D","release":"{release}"{more}}}"#
        )
    }

    fn urls(list: &[String]) -> Vec<String> {
        parse_subtitles(&format!(r#"{{"subtitles":[{}]}}"#, list.join(",")))
            .into_iter()
            .map(|track| track.url)
            .collect()
    }

    #[test]
    fn subtitles_made_for_cinema_recordings_are_left_out() {
        for release in [
            "Avengers.Endgame.2019.720p.HC.CAMRip.x264-MkvCage",
            "Spider-Man.2023.1080p.V.3.HD-TS-C1NEM4",
            "Deadpool & Wolverine (2024) 720p TSRip x265",
            "INDOXXI-[Joker-SD.360p]-Indonesia-1",
        ] {
            assert!(urls(&[one("https://s.test/a", "id", release, "")]).is_empty());
        }
        let titled = one("https://s.test/a", "id", "Camp.Rock.2008.WEBRip.x264", "");
        assert_eq!(urls(&[titled]).len(), 1);
    }

    #[test]
    fn each_language_keeps_its_first_plain_dialogue() {
        let list = [
            one(
                "https://s.test/1",
                "en",
                "A.WEB",
                r#","isHearingImpaired":true"#,
            ),
            one("https://s.test/2", "en", "A.WEB", r#","forced":true"#),
            one("https://s.test/3", "en-US", "A.WEB", ""),
            one(
                "https://s.test/4",
                "id",
                "A.WEB",
                r#","isHearingImpaired":true"#,
            ),
            one("http://s.test/5", "ms", "A.WEB", ""),
        ];
        assert_eq!(urls(&list), ["https://s.test/3", "https://s.test/4"]);
        assert!(parse_subtitles("not a list").is_empty());
    }

    #[test]
    fn an_episode_is_asked_for_by_its_place() {
        let spot = FilmSpot {
            season: 1,
            episode: 2,
        };
        let episode = FilmTarget::new(FilmRef::series(119_051), Some(spot)).unwrap();
        let body = search_body(episode);
        assert!(body.contains(r#""tmdbId":"119051""#));
        assert!(body.contains(r#""season":"1""#) && body.contains(r#""episode":"2""#));
        let movie = FilmTarget::new(FilmRef::movie(652), None).unwrap();
        assert!(!search_body(movie).contains("season"));
    }
}
