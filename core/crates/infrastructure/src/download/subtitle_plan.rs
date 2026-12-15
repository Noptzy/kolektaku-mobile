use domain::download::DownloadSubtitles;
use domain::settings::TranslationLanguage;
use domain::stream::{SubtitleTrack, SubtitleVariant};
use domain::translation::speaks_the_same;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Preferred {
    Target,
    Original,
    Neither,
}

#[derive(Debug, Clone, PartialEq)]
pub struct SubtitlePlan {
    pub original: Option<SubtitleTrack>,
    pub own: Option<SubtitleTrack>,
    pub translate_to: Option<TranslationLanguage>,
    pub preferred: Preferred,
}

const NAMES: [(&str, &str); 12] = [
    ("id", "Indonesia"),
    ("en", "Inggris"),
    ("ms", "Melayu"),
    ("ja", "Jepang"),
    ("ko", "Korea"),
    ("zh", "Mandarin"),
    ("ar", "Arab"),
    ("th", "Thai"),
    ("vi", "Vietnam"),
    ("es", "Spanyol"),
    ("pt", "Portugis"),
    ("fr", "Prancis"),
];

pub fn language_name(code: Option<&str>, fallback: &str) -> String {
    code.and_then(|code| NAMES.iter().find(|(short, _)| speaks_the_same(short, code)))
        .map_or_else(|| fallback.to_string(), |(_, name)| name.to_string())
}

fn full(tracks: &[SubtitleTrack]) -> impl Iterator<Item = &SubtitleTrack> {
    tracks
        .iter()
        .filter(|track| track.variant == SubtitleVariant::Full)
}

fn speaks(track: &SubtitleTrack, code: &str) -> bool {
    track
        .language
        .as_deref()
        .is_some_and(|language| speaks_the_same(language, code))
}

fn original_choice<'a>(
    tracks: &'a [SubtitleTrack],
    target: Option<&str>,
) -> Option<&'a SubtitleTrack> {
    let foreign: Vec<&SubtitleTrack> = tracks
        .iter()
        .filter(|track| target.is_none_or(|code| !speaks(track, code)))
        .collect();
    let full_foreign = || {
        foreign
            .iter()
            .copied()
            .filter(|track| track.variant == SubtitleVariant::Full)
    };
    full_foreign()
        .find(|track| speaks(track, "en"))
        .or_else(|| full_foreign().find(|track| track.is_default))
        .or_else(|| full_foreign().next())
        .or_else(|| foreign.first().copied())
}

pub fn plan_subtitles(
    tracks: &[SubtitleTrack],
    mode: DownloadSubtitles,
    target: TranslationLanguage,
) -> Option<SubtitlePlan> {
    let code = target.code();
    let own = code.and_then(|code| full(tracks).find(|track| speaks(track, code)).cloned());
    let original = original_choice(tracks, code).cloned();
    if own.is_none() && original.is_none() {
        return None;
    }
    let translate_to = (own.is_none() && code.is_some() && original.is_some()).then_some(target);
    let preferred = match mode {
        DownloadSubtitles::Translated => Preferred::Target,
        DownloadSubtitles::Original => Preferred::Original,
        DownloadSubtitles::Off => Preferred::Neither,
    };
    Some(SubtitlePlan {
        original,
        own,
        translate_to,
        preferred,
    })
}
