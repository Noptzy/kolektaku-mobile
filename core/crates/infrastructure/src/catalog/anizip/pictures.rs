use domain::error::SourceError;
use domain::media::{TitleArt, TitleLogo};
use serde_json::Value;

use super::episodes::fetch_mappings;
use crate::http::HttpClient;

const LOGO_RATIO: f32 = 800.0 / 310.0;
const LOGO_FOLDER: &str = "/clearlogo/";

fn picture_of<'a>(images: &'a [Value], kind: &str) -> Option<&'a str> {
    images
        .iter()
        .filter(|image| image.get("coverType").and_then(Value::as_str) == Some(kind))
        .filter_map(|image| image.get("url")?.as_str())
        .map(str::trim)
        .find(|url| url.starts_with("https://"))
}

pub fn parse_title_art(body: &str) -> TitleArt {
    let Ok(root) = serde_json::from_str::<Value>(body) else {
        return TitleArt::default();
    };
    let Some(images) = root.get("images").and_then(Value::as_array) else {
        return TitleArt::default();
    };
    let many = |kind: &str| picture_of(images, kind).map(str::to_string);
    let logo = picture_of(images, "Clearlogo").filter(|url| url.contains(LOGO_FOLDER));
    TitleArt {
        logo: logo.map(|url| TitleLogo {
            url: url.to_string(),
            ratio: LOGO_RATIO,
        }),
        wides: many("Fanart").into_iter().collect(),
        posters: many("Poster").into_iter().collect(),
    }
}

pub async fn title_art(http: &dyn HttpClient, anilist_id: u64) -> Result<TitleArt, SourceError> {
    Ok(parse_title_art(&fetch_mappings(http, anilist_id).await?))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn body(logo: &str) -> String {
        format!(
            r#"{{"images":[
            {{"coverType":"Banner","url":"https://img.test/banner.jpg"}},
            {{"coverType":"Poster","url":"https://img.test/poster.jpg"}},
            {{"coverType":"Fanart","url":"https://img.test/wide.jpg"}},
            {{"coverType":"Clearlogo","url":"{logo}"}}]}}"#
        )
    }

    #[test]
    fn the_wide_picture_the_poster_and_the_logo_are_read() {
        let art = parse_title_art(&body("https://img.test/v4/clearlogo/a.png"));
        assert_eq!(art.wides, ["https://img.test/wide.jpg"]);
        assert_eq!(art.posters, ["https://img.test/poster.jpg"]);
        let logo = art.logo.unwrap();
        assert_eq!(logo.url, "https://img.test/v4/clearlogo/a.png");
        assert!((logo.ratio - 2.58).abs() < 0.01);
    }

    #[test]
    fn a_square_icon_is_not_taken_for_a_logo() {
        let art = parse_title_art(&body("https://img.test/icons/a.jpg"));
        assert_eq!(art.logo, None);
        assert_eq!(art.wides.len(), 1);
    }

    #[test]
    fn an_unexpected_answer_or_an_unsafe_address_gives_nothing() {
        for odd in [
            "not json",
            "{}",
            r#"{"images":{}}"#,
            r#"{"images":[{"coverType":"Fanart","url":"http://img.test/a.jpg"},{"coverType":"Poster"}]}"#,
        ] {
            assert_eq!(parse_title_art(odd), TitleArt::default(), "{odd}");
        }
    }
}
