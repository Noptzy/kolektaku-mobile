use domain::stream::{SubtitleTrack, SubtitleVariant};
use serde::Deserialize;
use url::Url;

use super::languages::language_of;
use crate::sources::support::from_a_cinema;

const FILE_HOST: &str = ".strem.io";
const SCRAPS: [&str; 4] = ["clip", "trailer", "teaser", "sample"];
const DIGITAL: [&str; 10] = [
    "web", "webrip", "webdl", "bluray", "brrip", "bdrip", "bdremux", "remux", "amzn", "nf",
];

#[derive(Debug, Deserialize)]
struct RawList {
    subtitles: Vec<RawSubtitle>,
}

#[derive(Debug, Default, Deserialize)]
#[serde(rename_all = "camelCase", default)]
struct RawSubtitle {
    url: String,
    lang: String,
    subtitle_file_name: Option<String>,
    movie_release_name: Option<String>,
    release_format: Option<String>,
}

impl RawSubtitle {
    fn names(&self) -> impl Iterator<Item = &String> {
        [
            &self.subtitle_file_name,
            &self.movie_release_name,
            &self.release_format,
        ]
        .into_iter()
        .flatten()
    }

    fn mentions(&self, known: &[&str]) -> bool {
        self.names().any(|name| {
            name.to_lowercase()
                .split(|sign: char| !sign.is_alphanumeric())
                .any(|word| known.contains(&word))
        })
    }

    fn rank(&self) -> u8 {
        if self.names().any(|name| from_a_cinema(name)) {
            2
        } else {
            u8::from(!self.mentions(&DIGITAL))
        }
    }

    fn is_safe(&self) -> bool {
        Url::parse(&self.url).is_ok_and(|url| {
            url.scheme() == "https" && url.host_str().is_some_and(|host| host.ends_with(FILE_HOST))
        })
    }
}

pub fn parse_versions(body: &str) -> Vec<SubtitleTrack> {
    let Ok(raw) = serde_json::from_str::<RawList>(body) else {
        return Vec::new();
    };
    let mut known = raw.subtitles;
    known.retain(|one| one.is_safe() && !one.mentions(&SCRAPS));
    known.sort_by_key(RawSubtitle::rank);
    known
        .into_iter()
        .filter_map(|one| {
            let (language, name) = language_of(&one.lang)?;
            Some(SubtitleTrack {
                label: name.into(),
                language: Some(language.into()),
                variant: SubtitleVariant::Full,
                url: one.url,
                is_default: false,
            })
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn found(items: &str) -> Vec<(String, String)> {
        parse_versions(&format!(r#"{{"subtitles":[{items}]}}"#))
            .into_iter()
            .map(|track| (track.language.unwrap(), track.url))
            .collect()
    }

    #[test]
    fn digital_releases_come_first_and_cinema_ones_last() {
        let list = r#"{"url":"https://subs5.strem.io/1","lang":"ind","releaseFormat":"Cam"},
            {"url":"https://subs5.strem.io/3","lang":"eng"},
            {"url":"https://subs5.strem.io/4","lang":"ind","subtitleFileName":"A _ Film Clip.srt"},
            {"url":"https://subs5.strem.io/2","lang":"ind","movieReleaseName":"A.WEB-DL"}"#;
        let urls: Vec<String> = found(list).into_iter().map(|one| one.1).collect();
        assert_eq!(
            urls,
            [
                "https://subs5.strem.io/2",
                "https://subs5.strem.io/3",
                "https://subs5.strem.io/1"
            ]
        );
        assert_eq!(found(list)[0].0, "id");
    }

    #[test]
    fn unknown_languages_and_foreign_addresses_are_left_out() {
        let list = r#"{"url":"https://subs5.strem.io/1","lang":"xyz"},
            {"url":"http://subs5.strem.io/2","lang":"ind"},
            {"url":"https://evil.test/3","lang":"ind"}"#;
        assert!(found(list).is_empty());
        assert!(parse_versions("bukan daftar").is_empty());
    }
}
