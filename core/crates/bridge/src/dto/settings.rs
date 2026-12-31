use domain::settings::{
    AccentColor, AppSettings, ComicDirection, ComicView, HomeFocus, PictureLight,
    QualityPreference, ReadingFace, ReadingPaper, ReadingSize, ReadingSpacing, SubtitleBoxColor,
    SubtitleBoxOpacity, SubtitleColor, SubtitleEdge, SubtitleLanguage, SubtitleSize,
    TranslationLanguage, VoiceLanguage,
};
use domain::source::SourceId;

macro_rules! mirror_enum {
    ($dto:ident <-> $domain:ident { $($variant:ident),+ $(,)? }) => {
        #[derive(Debug, Clone, Copy, PartialEq, Eq)]
        pub enum $dto {
            $($variant),+
        }

        impl From<$domain> for $dto {
            fn from(value: $domain) -> Self {
                match value {
                    $($domain::$variant => Self::$variant),+
                }
            }
        }

        impl From<$dto> for $domain {
            fn from(value: $dto) -> Self {
                match value {
                    $($dto::$variant => Self::$variant),+
                }
            }
        }
    };
}

mirror_enum!(HomeFocusDto <-> HomeFocus { Anime, Manga, Novel, Film });
mirror_enum!(SubtitleLanguageDto <-> SubtitleLanguage { Indonesian, English, Off });
mirror_enum!(SubtitleSizeDto <-> SubtitleSize { Small, Medium, Large, Huge });
mirror_enum!(SubtitleColorDto <-> SubtitleColor { White, Yellow, Green, Cyan, Pink });
mirror_enum!(SubtitleEdgeDto <-> SubtitleEdge { None, Shadow, Outline });
mirror_enum!(SubtitleBoxColorDto <-> SubtitleBoxColor { Black, Gray, Navy });
mirror_enum!(SubtitleBoxOpacityDto <-> SubtitleBoxOpacity { Off, Light, Medium, Full });
mirror_enum!(QualityDto <-> QualityPreference { Auto, P1080, P720, P480, P360 });
mirror_enum!(ReadingSizeDto <-> ReadingSize { Smallest, Small, Medium, Large, Largest });
mirror_enum!(ReadingSpacingDto <-> ReadingSpacing { Tight, Normal, Loose });
mirror_enum!(VoiceLanguageDto <-> VoiceLanguage { Japanese, English });
mirror_enum!(ComicViewDto <-> ComicView { Scroll, Single, Double });
mirror_enum!(ComicDirectionDto <-> ComicDirection { LeftToRight, RightToLeft });
mirror_enum!(ReadingFaceDto <-> ReadingFace { Sans, Serif });
mirror_enum!(ReadingPaperDto <-> ReadingPaper { Dark, Cream, Light });
mirror_enum!(PictureLightDto <-> PictureLight { Auto, Original, Bright, Brighter });
mirror_enum!(TranslationLanguageDto <-> TranslationLanguage {
    Off, Indonesian, English, Malay, Japanese, Korean, Chinese, Arabic, Thai, Vietnamese,
    Filipino, Spanish, Portuguese, French, German, Russian, Hindi, Turkish
});

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SettingsDto {
    pub home_focus: HomeFocusDto,
    pub anime_source: Option<String>,
    pub subtitle_language: SubtitleLanguageDto,
    pub subtitle_size: SubtitleSizeDto,
    pub subtitle_color: SubtitleColorDto,
    pub subtitle_edge: SubtitleEdgeDto,
    pub subtitle_box_color: SubtitleBoxColorDto,
    pub subtitle_box_opacity: SubtitleBoxOpacityDto,
    pub quality: QualityDto,
    pub auto_next: bool,
    pub auto_skip: bool,
    pub accent: String,
    pub translation: TranslationLanguageDto,
    pub reading_size: ReadingSizeDto,
    pub reading_spacing: ReadingSpacingDto,
    pub continuous_reading: bool,
    pub voice: VoiceLanguageDto,
    pub glass_effect: bool,
    pub comic_view: ComicViewDto,
    pub comic_direction: ComicDirectionDto,
    pub reading_face: ReadingFaceDto,
    pub reading_paper: ReadingPaperDto,
    pub picture_light: PictureLightDto,
}

impl From<&AppSettings> for SettingsDto {
    fn from(settings: &AppSettings) -> Self {
        Self {
            home_focus: settings.home_focus.into(),
            anime_source: settings.anime_source.as_ref().map(ToString::to_string),
            subtitle_language: settings.subtitle_language.into(),
            subtitle_size: settings.subtitle_size.into(),
            subtitle_color: settings.subtitle_color.into(),
            subtitle_edge: settings.subtitle_edge.into(),
            subtitle_box_color: settings.subtitle_box_color.into(),
            subtitle_box_opacity: settings.subtitle_box_opacity.into(),
            quality: settings.quality.into(),
            auto_next: settings.auto_next,
            auto_skip: settings.auto_skip,
            accent: settings.accent.hex(),
            translation: settings.translation.into(),
            reading_size: settings.reading_size.into(),
            reading_spacing: settings.reading_spacing.into(),
            continuous_reading: settings.continuous_reading,
            glass_effect: settings.glass_effect,
            voice: settings.voice.into(),
            comic_view: settings.comic_view.into(),
            comic_direction: settings.comic_direction.into(),
            reading_face: settings.reading_face.into(),
            reading_paper: settings.reading_paper.into(),
            picture_light: settings.picture_light.into(),
        }
    }
}

impl From<&SettingsDto> for AppSettings {
    fn from(dto: &SettingsDto) -> Self {
        Self {
            home_focus: dto.home_focus.into(),
            anime_source: dto.anime_source.as_deref().map(SourceId::new),
            subtitle_language: dto.subtitle_language.into(),
            subtitle_size: dto.subtitle_size.into(),
            subtitle_color: dto.subtitle_color.into(),
            subtitle_edge: dto.subtitle_edge.into(),
            subtitle_box_color: dto.subtitle_box_color.into(),
            subtitle_box_opacity: dto.subtitle_box_opacity.into(),
            quality: dto.quality.into(),
            auto_next: dto.auto_next,
            auto_skip: dto.auto_skip,
            accent: AccentColor::parse(&dto.accent).unwrap_or_default(),
            translation: dto.translation.into(),
            reading_size: dto.reading_size.into(),
            reading_spacing: dto.reading_spacing.into(),
            continuous_reading: dto.continuous_reading,
            glass_effect: dto.glass_effect,
            voice: dto.voice.into(),
            comic_view: dto.comic_view.into(),
            comic_direction: dto.comic_direction.into(),
            reading_face: dto.reading_face.into(),
            reading_paper: dto.reading_paper.into(),
            picture_light: dto.picture_light.into(),
        }
    }
}
