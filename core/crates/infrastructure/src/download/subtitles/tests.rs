use std::sync::Arc;

use application::testing::FakeTranslator;
use domain::settings::TranslationLanguage;
use domain::stream::{SubtitleTrack, SubtitleVariant};

use super::SubtitleFetch;
use crate::download::subtitle_plan::{Preferred, SubtitlePlan};
use crate::http::{FakeHttp, HttpResponse};

const ENGLISH: &str = "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nHello\n";
const INDONESIAN: &str = "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nHalo\n";

fn track(label: &str, language: &str) -> SubtitleTrack {
    SubtitleTrack {
        label: label.into(),
        language: Some(language.into()),
        variant: SubtitleVariant::Full,
        url: format!("https://subs.test/{language}.vtt"),
        is_default: false,
    }
}

fn plan(own: bool, translate: bool, preferred: Preferred) -> SubtitlePlan {
    SubtitlePlan {
        original: Some(track("English", "en")),
        own: own.then(|| track("Indonesian", "id")),
        translate_to: translate.then_some(TranslationLanguage::Indonesian),
        preferred,
    }
}

fn fetch() -> SubtitleFetch {
    let http = FakeHttp::replying(|request| {
        Ok(match request.url.as_str() {
            "https://subs.test/en.vtt" => HttpResponse::new(200, ENGLISH),
            "https://subs.test/id.vtt" => HttpResponse::new(200, INDONESIAN),
            _ => HttpResponse::new(404, ""),
        })
    });
    SubtitleFetch {
        http: Arc::new(http),
        translator: Arc::new(FakeTranslator::prefixing("ID:")),
        headers: vec![("referer".into(), "https://site.test/".into())],
    }
}

async fn shown(fetch_plan: SubtitlePlan) -> Vec<(String, bool, String)> {
    fetch()
        .inputs(&fetch_plan)
        .await
        .into_iter()
        .map(|input| (input.name, input.default, input.cues[0].text.clone()))
        .collect()
}

fn row(name: &str, default: bool, text: &str) -> (String, bool, String) {
    (name.into(), default, text.into())
}

#[tokio::test]
async fn the_translation_comes_first_and_plays_by_default_with_the_original_behind_it() {
    assert_eq!(
        shown(plan(false, true, Preferred::Target)).await,
        vec![
            row("Indonesia (terjemahan otomatis)", true, "ID:Hello"),
            row("Inggris", false, "Hello"),
        ]
    );
}

#[tokio::test]
async fn the_original_setting_makes_the_original_play_first() {
    assert_eq!(
        shown(plan(false, true, Preferred::Original)).await,
        vec![
            row("Indonesia (terjemahan otomatis)", false, "ID:Hello"),
            row("Inggris", true, "Hello"),
        ]
    );
}

#[tokio::test]
async fn subtitles_off_keeps_both_tracks_without_a_default() {
    assert_eq!(
        shown(plan(true, false, Preferred::Neither)).await,
        vec![
            row("Indonesia", false, "Halo"),
            row("Inggris", false, "Hello")
        ]
    );
}

#[tokio::test]
async fn a_human_made_target_track_is_used_as_it_is() {
    assert_eq!(
        shown(plan(true, false, Preferred::Target)).await,
        vec![
            row("Indonesia", true, "Halo"),
            row("Inggris", false, "Hello")
        ]
    );
}

#[tokio::test]
async fn without_translation_the_original_alone_plays() {
    assert_eq!(
        shown(plan(false, false, Preferred::Target)).await,
        vec![row("Inggris", true, "Hello")]
    );
}

#[tokio::test]
async fn a_subtitle_that_cannot_be_fetched_is_simply_left_out() {
    let mut missing = plan(false, true, Preferred::Target);
    missing.original = Some(track("Arabic", "ar"));
    assert!(shown(missing).await.is_empty());
}
