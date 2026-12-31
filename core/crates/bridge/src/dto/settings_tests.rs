use domain::settings::{
    AccentColor, AppSettings, ComicDirection, ComicView, HomeFocus, PictureLight,
    QualityPreference, ReadingFace, ReadingPaper, ReadingSize, ReadingSpacing, SubtitleBoxColor,
    SubtitleBoxOpacity, SubtitleColor, SubtitleEdge, SubtitleLanguage, SubtitleSize,
    TranslationLanguage, VoiceLanguage,
};
use domain::source::SourceId;

use super::settings::*;

#[test]
fn the_defaults_survive_the_dto_and_back() {
    let defaults = AppSettings::default();
    let back = AppSettings::from(&SettingsDto::from(&defaults));
    assert_eq!(back, defaults);
}

#[test]
fn a_changed_set_survives_the_dto_and_back() {
    let changed = AppSettings {
        home_focus: HomeFocus::Novel,
        anime_source: Some(SourceId::new("x")),
        subtitle_language: SubtitleLanguage::Off,
        subtitle_size: SubtitleSize::Huge,
        subtitle_color: SubtitleColor::Cyan,
        subtitle_edge: SubtitleEdge::Outline,
        subtitle_box_color: SubtitleBoxColor::Gray,
        subtitle_box_opacity: SubtitleBoxOpacity::Light,
        quality: QualityPreference::P360,
        auto_next: false,
        auto_skip: true,
        accent: AccentColor::parse("#00FF00").unwrap(),
        translation: TranslationLanguage::Korean,
        reading_size: ReadingSize::Largest,
        reading_spacing: ReadingSpacing::Tight,
        continuous_reading: false,
        voice: VoiceLanguage::English,
        glass_effect: false,
        comic_view: ComicView::Double,
        comic_direction: ComicDirection::RightToLeft,
        reading_face: ReadingFace::Serif,
        reading_paper: ReadingPaper::Cream,
        picture_light: PictureLight::Bright,
    };
    let dto = SettingsDto::from(&changed);
    assert_eq!(dto.anime_source.as_deref(), Some("x"));
    assert_eq!(dto.quality, QualityDto::P360);
    assert_eq!(dto.translation, TranslationLanguageDto::Korean);
    assert_eq!(dto.reading_size, ReadingSizeDto::Largest);
    assert_eq!(dto.reading_spacing, ReadingSpacingDto::Tight);
    assert_eq!(AppSettings::from(&dto), changed);
}

#[test]
fn every_translation_language_survives_the_dto_and_back() {
    for language in TranslationLanguage::ALL {
        let settings = AppSettings {
            translation: language,
            ..AppSettings::default()
        };
        let back = AppSettings::from(&SettingsDto::from(&settings));
        assert_eq!(back.translation, language);
    }
}

#[test]
fn the_accent_round_trips_as_hex_text() {
    let changed = AppSettings {
        accent: AccentColor::parse("#1E90FF").unwrap(),
        ..AppSettings::default()
    };
    let dto = SettingsDto::from(&changed);
    assert_eq!(dto.accent, "#1E90FF");
    assert_eq!(AppSettings::from(&dto).accent, changed.accent);
}

#[test]
fn a_broken_accent_in_the_dto_falls_back_to_the_default() {
    let dto = SettingsDto {
        accent: "not-a-color".into(),
        ..SettingsDto::from(&AppSettings::default())
    };
    assert_eq!(AppSettings::from(&dto).accent, AccentColor::default());
}
