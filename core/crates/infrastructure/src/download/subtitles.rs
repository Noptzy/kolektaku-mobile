use std::sync::Arc;

use application::ports::Translator;
use application::streaming::{Cue, parse_vtt};
use application::translation::TranslateCues;
use domain::error::SourceError;
use domain::stream::SubtitleTrack;
use domain::translation::LanguageRoute;

use super::mux::SubtitleInput;
use super::subtitle_plan::{Preferred, SubtitlePlan, language_name};
use crate::http::{HttpClient, HttpRequest};

pub struct SubtitleFetch {
    pub http: Arc<dyn HttpClient>,
    pub translator: Arc<dyn Translator>,
    pub headers: Vec<(String, String)>,
}

impl SubtitleFetch {
    async fn cues(&self, url: &str) -> Result<Vec<Cue>, SourceError> {
        let request = self
            .headers
            .iter()
            .fold(HttpRequest::get(url), |request, (name, value)| {
                request.with_header(name, value)
            });
        let response = self.http.send(request).await?;
        if !response.is_success() {
            return Err(SourceError::Unavailable(format!(
                "subtitle answered {}",
                response.status
            )));
        }
        Ok(parse_vtt(&response.body))
    }

    async fn usable_cues(&self, track: Option<&SubtitleTrack>) -> Option<Vec<Cue>> {
        let cues = self.cues(&track?.url).await.ok()?;
        (!cues.is_empty()).then_some(cues)
    }

    async fn translated(&self, plan: &SubtitlePlan, cues: &[Cue]) -> Option<SubtitleInput> {
        let target = plan.translate_to?;
        let language = plan.original.as_ref()?.language.clone();
        let route = LanguageRoute::new(language.as_deref(), target)?;
        let outcome = TranslateCues::new(self.translator.clone())
            .execute(cues.to_vec(), &route, 0)
            .await;
        if !outcome.translated {
            return None;
        }
        let code = route.target_code().to_string();
        Some(SubtitleInput {
            name: format!(
                "{} (terjemahan otomatis)",
                language_name(Some(&code), &code)
            ),
            language: Some(code),
            default: false,
            cues: outcome.cues,
        })
    }

    pub async fn inputs(&self, plan: &SubtitlePlan) -> Vec<SubtitleInput> {
        let original_cues = self.usable_cues(plan.original.as_ref()).await;
        let target = match (&plan.own, &original_cues) {
            (Some(own), _) => self
                .usable_cues(Some(own))
                .await
                .map(|cues| input_of(own, cues)),
            (None, Some(cues)) => self.translated(plan, cues).await,
            (None, None) => None,
        };
        let original = plan
            .original
            .as_ref()
            .zip(original_cues)
            .map(|(track, cues)| input_of(track, cues));
        with_default(target, original, plan.preferred)
    }
}

fn input_of(track: &SubtitleTrack, cues: Vec<Cue>) -> SubtitleInput {
    SubtitleInput {
        name: language_name(track.language.as_deref(), &track.label),
        language: track.language.clone(),
        default: false,
        cues,
    }
}

fn with_default(
    target: Option<SubtitleInput>,
    original: Option<SubtitleInput>,
    preferred: Preferred,
) -> Vec<SubtitleInput> {
    let mut inputs: Vec<SubtitleInput> = target.into_iter().chain(original).collect();
    let chosen = match preferred {
        Preferred::Neither => None,
        Preferred::Original => inputs.len().checked_sub(1),
        Preferred::Target => Some(0),
    };
    if let Some(input) = chosen.and_then(|index| inputs.get_mut(index)) {
        input.default = true;
    }
    inputs
}

#[cfg(test)]
mod tests;
