mod accent;
mod app_settings;
#[cfg(test)]
mod app_settings_tests;
mod home_focus;
mod keyed;
mod picture;
mod quality;
mod reading_look;
mod reading_page;
mod setting_keys;
mod subtitle;
mod translation;
mod voice;

pub use accent::AccentColor;
pub use app_settings::AppSettings;
pub use home_focus::HomeFocus;
pub use picture::PictureLight;
pub use quality::QualityPreference;
pub use reading_look::{ReadingSize, ReadingSpacing};
pub use reading_page::{ComicDirection, ComicView, ReadingFace, ReadingPaper};
pub use setting_keys::{OLD_SETTING_KEYS, SETTING_KEYS};
pub use subtitle::{
    SubtitleBoxColor, SubtitleBoxOpacity, SubtitleColor, SubtitleEdge, SubtitleLanguage,
    SubtitleSize,
};
pub use translation::TranslationLanguage;
pub use voice::VoiceLanguage;
