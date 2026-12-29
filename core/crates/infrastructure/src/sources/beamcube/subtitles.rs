use domain::stream::{SubtitleTrack, SubtitleVariant};
use serde::Deserialize;
use url::Url;

#[derive(Debug, Deserialize)]
struct RawTracks {
    tracks: Vec<RawTrack>,
}

#[derive(Debug, Deserialize)]
struct RawTrack {
    language: String,
    label: String,
    #[serde(default)]
    sdh: bool,
    src: String,
}

fn short_code(language: &str) -> String {
    language
        .split('-')
        .next()
        .unwrap_or_default()
        .to_lowercase()
}

fn same_site(base: &Url, address: &str) -> Option<String> {
    let url = base.join(address).ok()?;
    (url.origin() == base.origin()).then(|| url.to_string())
}

pub fn parse_subtitles(body: &str, base_url: &str) -> Vec<SubtitleTrack> {
    let (Ok(raw), Ok(base)) = (
        serde_json::from_str::<RawTracks>(body),
        Url::parse(base_url),
    ) else {
        return Vec::new();
    };
    let spoken: Vec<String> = raw
        .tracks
        .iter()
        .filter(|track| !track.sdh)
        .map(|track| short_code(&track.language))
        .collect();
    raw.tracks
        .into_iter()
        .filter_map(|track| {
            let language = short_code(&track.language);
            let only_sdh = track.sdh && !spoken.contains(&language);
            let variant = if track.sdh && !only_sdh {
                SubtitleVariant::Sdh
            } else {
                SubtitleVariant::Full
            };
            Some(SubtitleTrack {
                url: same_site(&base, &track.src)?,
                label: track.label.trim().to_string(),
                language: Some(language).filter(|code| !code.is_empty()),
                variant,
                is_default: false,
            })
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    const BASE: &str = "https://embed.beamcube.top";

    fn tracks() -> Vec<SubtitleTrack> {
        parse_subtitles(&fixtures::beamcube("subtitles.json"), BASE)
    }

    fn find(language: &str) -> Vec<SubtitleTrack> {
        tracks()
            .into_iter()
            .filter(|track| track.language.as_deref() == Some(language))
            .collect()
    }

    #[test]
    fn the_indonesian_dialogue_track_comes_with_a_whole_address() {
        let indonesian = find("id");
        assert_eq!(indonesian[0].variant, SubtitleVariant::Full);
        assert_eq!(
            indonesian[0].url,
            "https://embed.beamcube.top/subs/cno/movie/693134/id-plain.vtt"
        );
        assert_eq!(indonesian[1].variant, SubtitleVariant::Sdh);
    }

    #[test]
    fn a_language_with_only_a_hearing_impaired_track_still_counts() {
        assert_eq!(find("ms")[0].variant, SubtitleVariant::Full);
    }

    #[test]
    fn regions_are_folded_into_their_language() {
        assert_eq!(find("pt")[0].label, "Portuguese (Brazil)");
    }

    #[test]
    fn tracks_of_other_sites_and_broken_answers_are_dropped() {
        assert!(find("xx").is_empty());
        assert!(parse_subtitles("<html>", BASE).is_empty());
        assert!(parse_subtitles(r#"{"tracks":[]}"#, BASE).is_empty());
    }
}
