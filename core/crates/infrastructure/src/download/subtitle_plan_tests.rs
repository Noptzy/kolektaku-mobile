use domain::download::DownloadSubtitles;
use domain::settings::TranslationLanguage;
use domain::stream::{SubtitleTrack, SubtitleVariant};

use super::subtitle_plan::*;

fn track(label: &str, language: &str, variant: SubtitleVariant) -> SubtitleTrack {
    SubtitleTrack {
        label: label.into(),
        language: Some(language.into()),
        variant,
        url: format!("https://subs.test/{label}.vtt"),
        is_default: false,
    }
}

fn tracks() -> Vec<SubtitleTrack> {
    vec![
        track("English - Forced", "en", SubtitleVariant::Forced),
        track("Arabic", "ar", SubtitleVariant::Full),
        track("English", "en", SubtitleVariant::Full),
    ]
}

fn labels(plan: &SubtitlePlan) -> (Option<&str>, Option<&str>) {
    (
        plan.own.as_ref().map(|track| track.label.as_str()),
        plan.original.as_ref().map(|track| track.label.as_str()),
    )
}

#[test]
fn a_human_made_target_track_is_kept_beside_the_english_original() {
    let mut all = tracks();
    all.push(track("Indonesian", "id", SubtitleVariant::Full));
    let plan = plan_subtitles(
        &all,
        DownloadSubtitles::Translated,
        TranslationLanguage::Indonesian,
    )
    .unwrap();
    assert_eq!(labels(&plan), (Some("Indonesian"), Some("English")));
    assert_eq!(plan.translate_to, None);
    assert_eq!(plan.preferred, Preferred::Target);
}

#[test]
fn without_a_target_track_the_english_original_is_translated() {
    let plan = plan_subtitles(
        &tracks(),
        DownloadSubtitles::Translated,
        TranslationLanguage::Indonesian,
    )
    .unwrap();
    assert_eq!(labels(&plan), (None, Some("English")));
    assert_eq!(plan.translate_to, Some(TranslationLanguage::Indonesian));
}

#[test]
fn the_setting_only_picks_which_track_plays_first() {
    let original = plan_subtitles(
        &tracks(),
        DownloadSubtitles::Original,
        TranslationLanguage::Indonesian,
    )
    .unwrap();
    assert_eq!(original.preferred, Preferred::Original);
    assert_eq!(original.translate_to, Some(TranslationLanguage::Indonesian));
    let off = plan_subtitles(
        &tracks(),
        DownloadSubtitles::Off,
        TranslationLanguage::Indonesian,
    )
    .unwrap();
    assert_eq!(off.preferred, Preferred::Neither);
    assert_eq!(labels(&off), (None, Some("English")));
}

#[test]
fn with_translation_off_only_the_original_is_kept() {
    let plan = plan_subtitles(
        &tracks(),
        DownloadSubtitles::Translated,
        TranslationLanguage::Off,
    )
    .unwrap();
    assert_eq!(labels(&plan), (None, Some("English")));
    assert_eq!(plan.translate_to, None);
}

#[test]
fn a_title_with_only_a_target_track_has_no_original() {
    let only = vec![track("Indonesian", "id", SubtitleVariant::Full)];
    let plan = plan_subtitles(
        &only,
        DownloadSubtitles::Translated,
        TranslationLanguage::Indonesian,
    )
    .unwrap();
    assert_eq!(labels(&plan), (Some("Indonesian"), None));
    assert!(
        plan_subtitles(
            &[],
            DownloadSubtitles::Translated,
            TranslationLanguage::Indonesian
        )
        .is_none()
    );
}

#[test]
fn track_names_are_shown_in_indonesian() {
    assert_eq!(language_name(Some("en"), "English"), "Inggris");
    assert_eq!(language_name(Some("xx"), "Lain"), "Lain");
    assert_eq!(language_name(None, "Asli"), "Asli");
}
