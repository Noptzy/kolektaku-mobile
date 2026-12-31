use super::accent::AccentColor;
use super::home_focus::HomeFocus;
use super::picture::PictureLight;
use super::quality::QualityPreference;
use super::reading_look::{ReadingSize, ReadingSpacing};
use super::reading_page::{ComicDirection, ComicView, ReadingFace, ReadingPaper};
use super::setting_keys::*;
use super::subtitle::{
    SubtitleBoxColor, SubtitleBoxOpacity, SubtitleColor, SubtitleEdge, SubtitleLanguage,
    SubtitleSize,
};
use super::translation::TranslationLanguage;
use super::voice::VoiceLanguage;
use crate::source::SourceId;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AppSettings {
    pub home_focus: HomeFocus,
    pub anime_source: Option<SourceId>,
    pub subtitle_language: SubtitleLanguage,
    pub subtitle_size: SubtitleSize,
    pub subtitle_color: SubtitleColor,
    pub subtitle_edge: SubtitleEdge,
    pub subtitle_box_color: SubtitleBoxColor,
    pub subtitle_box_opacity: SubtitleBoxOpacity,
    pub quality: QualityPreference,
    pub auto_next: bool,
    pub auto_skip: bool,
    pub accent: AccentColor,
    pub translation: TranslationLanguage,
    pub reading_size: ReadingSize,
    pub reading_spacing: ReadingSpacing,
    pub continuous_reading: bool,
    pub voice: VoiceLanguage,
    pub glass_effect: bool,
    pub comic_view: ComicView,
    pub comic_direction: ComicDirection,
    pub reading_face: ReadingFace,
    pub reading_paper: ReadingPaper,
    pub picture_light: PictureLight,
}

impl Default for AppSettings {
    fn default() -> Self {
        Self {
            home_focus: HomeFocus::default(),
            anime_source: None,
            subtitle_language: SubtitleLanguage::default(),
            subtitle_size: SubtitleSize::default(),
            subtitle_color: SubtitleColor::default(),
            subtitle_edge: SubtitleEdge::default(),
            subtitle_box_color: SubtitleBoxColor::default(),
            subtitle_box_opacity: SubtitleBoxOpacity::default(),
            quality: QualityPreference::default(),
            auto_next: true,
            auto_skip: false,
            accent: AccentColor::default(),
            translation: TranslationLanguage::default(),
            reading_size: ReadingSize::default(),
            reading_spacing: ReadingSpacing::default(),
            continuous_reading: true,
            voice: VoiceLanguage::default(),
            glass_effect: true,
            comic_view: ComicView::default(),
            comic_direction: ComicDirection::default(),
            reading_face: ReadingFace::default(),
            reading_paper: ReadingPaper::default(),
            picture_light: PictureLight::default(),
        }
    }
}

fn flag(value: bool) -> String {
    if value { "1" } else { "0" }.to_string()
}

fn read_flag(text: Option<String>, fallback: bool) -> bool {
    match text.as_deref() {
        Some("1") => true,
        Some("0") => false,
        _ => fallback,
    }
}

fn chosen<T: Default>(text: Option<String>, parse: impl Fn(&str) -> Option<T>) -> T {
    text.as_deref().and_then(parse).unwrap_or_default()
}

impl AppSettings {
    pub fn entries(&self) -> Vec<(&'static str, String)> {
        vec![
            (HOME_FOCUS, self.home_focus.key().to_string()),
            (
                ANIME_SOURCE,
                self.anime_source
                    .as_ref()
                    .map(ToString::to_string)
                    .unwrap_or_default(),
            ),
            (SUBTITLE_LANGUAGE, self.subtitle_language.key().to_string()),
            (SUBTITLE_SIZE, self.subtitle_size.key().to_string()),
            (SUBTITLE_COLOR, self.subtitle_color.key().to_string()),
            (SUBTITLE_EDGE, self.subtitle_edge.key().to_string()),
            (
                SUBTITLE_BOX_COLOR,
                self.subtitle_box_color.key().to_string(),
            ),
            (
                SUBTITLE_BOX_OPACITY,
                self.subtitle_box_opacity.key().to_string(),
            ),
            (QUALITY, self.quality.key().to_string()),
            (AUTO_NEXT, flag(self.auto_next)),
            (AUTO_SKIP, flag(self.auto_skip)),
            (ACCENT_COLOR, self.accent.hex()),
            (TRANSLATION_LANGUAGE, self.translation.key().to_string()),
            (READING_SIZE, self.reading_size.key().to_string()),
            (READING_SPACING, self.reading_spacing.key().to_string()),
            (CONTINUOUS_READING, flag(self.continuous_reading)),
            (VOICE_LANGUAGE, self.voice.key().to_string()),
            (GLASS_EFFECT, flag(self.glass_effect)),
            (COMIC_VIEW, self.comic_view.key().to_string()),
            (COMIC_DIRECTION, self.comic_direction.key().to_string()),
            (READING_FACE, self.reading_face.key().to_string()),
            (READING_PAPER, self.reading_paper.key().to_string()),
            (PICTURE_LIGHT, self.picture_light.key().to_string()),
        ]
    }

    pub fn from_lookup(lookup: impl Fn(&str) -> Option<String>) -> Self {
        let fallback = Self::default();
        let source = lookup(ANIME_SOURCE)
            .map(|text| text.trim().to_string())
            .filter(|text| !text.is_empty())
            .map(SourceId::new);
        Self {
            home_focus: lookup(HOME_FOCUS)
                .and_then(|text| HomeFocus::parse(&text))
                .unwrap_or_else(|| HomeFocus::from_old_flag(lookup(OLD_PREFERS_ANIME).as_deref())),
            anime_source: source,
            subtitle_language: chosen(lookup(SUBTITLE_LANGUAGE), SubtitleLanguage::parse),
            subtitle_size: chosen(lookup(SUBTITLE_SIZE), SubtitleSize::parse),
            subtitle_color: chosen(lookup(SUBTITLE_COLOR), SubtitleColor::parse),
            subtitle_edge: chosen(lookup(SUBTITLE_EDGE), SubtitleEdge::parse),
            subtitle_box_color: chosen(lookup(SUBTITLE_BOX_COLOR), SubtitleBoxColor::parse),
            subtitle_box_opacity: chosen(lookup(SUBTITLE_BOX_OPACITY), SubtitleBoxOpacity::parse),
            quality: chosen(lookup(QUALITY), QualityPreference::parse),
            auto_next: read_flag(lookup(AUTO_NEXT), fallback.auto_next),
            auto_skip: read_flag(lookup(AUTO_SKIP), fallback.auto_skip),
            accent: chosen(lookup(ACCENT_COLOR), AccentColor::parse),
            translation: chosen(lookup(TRANSLATION_LANGUAGE), TranslationLanguage::parse),
            reading_size: chosen(lookup(READING_SIZE), ReadingSize::parse),
            reading_spacing: chosen(lookup(READING_SPACING), ReadingSpacing::parse),
            continuous_reading: read_flag(lookup(CONTINUOUS_READING), fallback.continuous_reading),
            voice: chosen(lookup(VOICE_LANGUAGE), VoiceLanguage::parse),
            glass_effect: read_flag(lookup(GLASS_EFFECT), fallback.glass_effect),
            comic_view: chosen(lookup(COMIC_VIEW), ComicView::parse),
            comic_direction: chosen(lookup(COMIC_DIRECTION), ComicDirection::parse),
            reading_face: chosen(lookup(READING_FACE), ReadingFace::parse),
            reading_paper: chosen(lookup(READING_PAPER), ReadingPaper::parse),
            picture_light: chosen(lookup(PICTURE_LIGHT), PictureLight::parse),
        }
    }
}
