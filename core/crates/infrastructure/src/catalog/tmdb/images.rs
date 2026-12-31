use domain::error::SourceError;
use domain::media::{TitleArt, TitleLogo};
use serde::Deserialize;

use super::client::TmdbClient;
use super::model::TmdbRef;
use super::url::{backdrop_url, image_url, images_url};

const LOGO_SIZE: &str = "w500";
const POSTER_SIZE: &str = "w780";
const ENGLISH: &str = "en";
const DRAWING: &str = ".svg";
const MOST_PICTURES: usize = 12;

#[derive(Debug, Deserialize)]
pub struct RawImages {
    #[serde(default)]
    pub logos: Vec<RawPicture>,
    #[serde(default)]
    pub backdrops: Vec<RawPicture>,
    #[serde(default)]
    pub posters: Vec<RawPicture>,
}

#[derive(Debug, Deserialize)]
pub struct RawPicture {
    pub aspect_ratio: Option<f32>,
    pub iso_639_1: Option<String>,
    pub file_path: Option<String>,
}

impl RawPicture {
    fn is_drawing(&self) -> bool {
        self.file_path
            .as_deref()
            .is_some_and(|path| path.to_ascii_lowercase().ends_with(DRAWING))
    }

    fn logo_place(&self) -> u8 {
        match self.iso_639_1.as_deref() {
            Some(ENGLISH) => 0,
            None => 1,
            Some(_) => 2,
        }
    }
}

fn logo_of(raw: &RawPicture) -> Option<TitleLogo> {
    Some(TitleLogo {
        url: image_url(LOGO_SIZE, raw.file_path.as_deref())?,
        ratio: raw.aspect_ratio.filter(|ratio| *ratio > 0.0)?,
    })
}

fn best_logo(mut raw: Vec<RawPicture>) -> Option<TitleLogo> {
    raw.retain(|picture| !picture.is_drawing());
    raw.sort_by_key(RawPicture::logo_place);
    raw.iter().find_map(logo_of)
}

fn poster_url(path: Option<&str>) -> Option<String> {
    image_url(POSTER_SIZE, path)
}

fn addresses(raw: &[RawPicture], address: fn(Option<&str>) -> Option<String>) -> Vec<String> {
    raw.iter()
        .filter_map(|picture| address(picture.file_path.as_deref()))
        .take(MOST_PICTURES)
        .collect()
}

pub fn map_images(mut raw: RawImages) -> TitleArt {
    raw.backdrops
        .sort_by_key(|picture| picture.iso_639_1.is_some());
    TitleArt {
        logo: best_logo(raw.logos),
        wides: addresses(&raw.backdrops, backdrop_url),
        posters: addresses(&raw.posters, poster_url),
    }
}

impl TmdbClient {
    pub async fn images(&self, target: TmdbRef) -> Result<TitleArt, SourceError> {
        Ok(map_images(
            self.read(images_url(self.base(), target)).await?,
        ))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str) -> TitleArt {
        map_images(serde_json::from_str(json).unwrap())
    }

    #[test]
    fn the_english_logo_wins_and_drawings_are_skipped() {
        let art = read(&fixtures::tmdb("images.json"));
        let logo = art.logo.unwrap();
        assert_eq!(
            logo.url,
            "https://image.tmdb.org/t/p/w500/9F7daAmibx8ZHTE17CdM5FAwiHE.png"
        );
        assert_eq!(logo.ratio, 2.883);
    }

    #[test]
    fn a_logo_without_a_language_comes_before_a_foreign_one() {
        let art = read(
            r#"{"logos":[{"aspect_ratio":2,"iso_639_1":"ja","file_path":"/ja.png"},
            {"aspect_ratio":3,"iso_639_1":null,"file_path":"/plain.png"}]}"#,
        );
        assert!(art.logo.unwrap().url.ends_with("/plain.png"));
        let only = read(r#"{"logos":[{"aspect_ratio":2,"iso_639_1":"ja","file_path":"/ja.png"}]}"#);
        assert!(only.logo.unwrap().url.ends_with("/ja.png"));
    }

    #[test]
    fn wide_pictures_without_words_come_first() {
        let art = read(&fixtures::tmdb("images.json"));
        assert_eq!(art.wides.len(), 3);
        assert!(art.wides[0].ends_with("/w1280/2rmK7mnchw9Xr3XdiTFSxTTLXqv.jpg"));
        assert!(art.wides[2].ends_with("/hRb50fOGcXic3NO6kUnL9hRXwsg.jpg"));
        assert!(art.posters[0].ends_with("/w780/dB4EDhre2dsC2kxYDavyKWqLQwi.jpg"));
    }

    #[test]
    fn an_empty_answer_has_no_pictures() {
        assert_eq!(read(r#"{"id":1}"#), TitleArt::default());
    }
}
