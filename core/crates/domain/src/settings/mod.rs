mod accent;
mod app_settings;
#[cfg(test)]
mod app_settings_tests;
mod home_focus;
mod keyed;
mod quality;
mod reading_look;
mod subtitle;
mod translation;

pub use accent::AccentColor;
pub use app_settings::{AppSettings, OLD_SETTING_KEYS, SETTING_KEYS};
pub use home_focus::HomeFocus;
pub use quality::QualityPreference;
pub use reading_look::{ReadingSize, ReadingSpacing};
pub use subtitle::{
    SubtitleBoxColor, SubtitleBoxOpacity, SubtitleColor, SubtitleEdge, SubtitleLanguage,
    SubtitleSize,
};
pub use translation::TranslationLanguage;
