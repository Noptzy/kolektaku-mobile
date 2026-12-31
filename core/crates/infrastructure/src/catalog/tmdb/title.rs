use domain::media::{Trailer, TrailerSite};

use super::availability::indonesian_providers;
use super::model::{SeasonSpan, TmdbTitle};
use super::schema::{RawSpan, RawTitle, RawVideo};
use super::url::backdrop_url;
use crate::catalog::day::day_number;

pub fn written(text: Option<String>) -> Option<String> {
    text.map(|text| text.trim().to_string())
        .filter(|text| !text.is_empty())
}

pub fn is_readable(title: &str) -> bool {
    title.chars().any(|sign| sign.is_ascii_alphanumeric())
}

fn rank(video: &RawVideo) -> Option<u8> {
    let kind = match video.kind.as_deref()? {
        "Trailer" => 0,
        "Teaser" => 2,
        _ => return None,
    };
    Some(kind + u8::from(video.official != Some(true)))
}

pub fn pick_trailer(videos: Vec<RawVideo>) -> Option<Trailer> {
    videos
        .into_iter()
        .filter(|video| video.site.as_deref() == Some("YouTube"))
        .filter_map(|video| Some((rank(&video)?, written(video.key)?)))
        .min_by_key(|(rank, _)| *rank)
        .map(|(_, video_id)| Trailer {
            site: TrailerSite::Youtube,
            thumbnail_url: Some(format!("https://i.ytimg.com/vi/{video_id}/hqdefault.jpg")),
            video_id,
        })
}

fn spans(raw: Vec<RawSpan>) -> Vec<SeasonSpan> {
    let mut spans: Vec<SeasonSpan> = raw
        .into_iter()
        .filter(|season| season.season_number > 0)
        .filter_map(|season| {
            Some(SeasonSpan {
                number: season.season_number,
                starts: day_number(season.air_date.as_deref()?)?,
            })
        })
        .collect();
    spans.sort_by_key(|span| span.starts);
    spans
}

pub fn map_title(raw: RawTitle) -> TmdbTitle {
    TmdbTitle {
        overview: written(raw.overview),
        backdrop_url: backdrop_url(raw.backdrop_path.as_deref()),
        trailer: raw.videos.and_then(|videos| pick_trailer(videos.results)),
        providers: indonesian_providers(raw.providers),
        seasons: spans(raw.seasons),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str) -> TmdbTitle {
        map_title(serde_json::from_str(json).unwrap())
    }

    #[test]
    fn a_documented_show_keeps_its_text_picture_and_regular_seasons() {
        let title = read(&fixtures::tmdb("show.json"));
        assert!(title.overview.unwrap().starts_with("Seven noble families"));
        assert!(title.backdrop_url.unwrap().contains("/w1280/"));
        assert_eq!(title.seasons.len(), 8);
        assert_eq!(title.seasons[0].number, 1);
        assert_eq!(title.trailer.unwrap().video_id, "bjqEWgDVPe0");
    }

    #[test]
    fn an_official_trailer_beats_a_fan_trailer_and_a_teaser() {
        let title = read(
            r#"{"id":1,"videos":{"results":[
            {"key":"teaser","site":"YouTube","type":"Teaser","official":true},
            {"key":"fan","site":"YouTube","type":"Trailer","official":false},
            {"key":"vimeo","site":"Vimeo","type":"Trailer","official":true},
            {"key":"real","site":"YouTube","type":"Trailer","official":true}]}}"#,
        );
        assert_eq!(title.trailer.unwrap().video_id, "real");
    }

    #[test]
    fn what_the_service_does_not_know_stays_empty() {
        assert_eq!(read(r#"{"id":1,"overview":"  "}"#), TmdbTitle::default());
        let undated = read(r#"{"id":1,"seasons":[{"season_number":1,"air_date":null}]}"#);
        assert!(undated.seasons.is_empty());
    }

    #[test]
    fn numbers_and_latin_letters_are_readable() {
        assert!(is_readable("1917") && is_readable("Amélie"));
        assert!(!is_readable("기생충"));
    }

    #[test]
    fn written_text_is_trimmed_and_never_blank() {
        assert_eq!(written(Some(" a ".into())).as_deref(), Some("a"));
        assert_eq!(written(Some("  ".into())), None);
        assert_eq!(written(None), None);
    }
}
