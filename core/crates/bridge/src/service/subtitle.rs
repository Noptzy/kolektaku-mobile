use application::ports::MetadataCatalog;
use application::streaming::{Cue, parse_vtt};
use application::translation::TranslateCues;
use domain::error::SourceError;
use domain::translation::LanguageRoute;
use infrastructure::http::HttpRequest;

use crate::dto::cues::{CueDto, CuePlanDto};
use crate::dto::stream::HeaderDto;
use crate::error::BridgeError;
use crate::state::AppState;

const FORWARDED: [&str; 2] = ["referer", "origin"];
pub const TORRENT_CUES: &str = "torrent://";

fn secure(address: &str) -> bool {
    address
        .strip_prefix("https://")
        .is_some_and(|rest| rest.split('/').next().is_some_and(|host| !host.is_empty()))
}

pub fn read_cues(body: &str) -> Vec<Cue> {
    parse_vtt(body)
}

async fn download<C: MetadataCatalog>(
    state: &AppState<C>,
    url: &str,
    headers: &[HeaderDto],
) -> Result<Vec<Cue>, BridgeError> {
    if let Some(index) = url.trim().strip_prefix(TORRENT_CUES) {
        let index = index.parse().unwrap_or(usize::MAX);
        return super::torrent::cues(state, index)
            .ok_or_else(|| BridgeError::not_found("this torrent subtitle is gone"));
    }
    if !secure(url.trim()) {
        return Err(BridgeError::not_found("the subtitle address is not secure"));
    }
    let mut request = HttpRequest::get(url.trim());
    for header in headers {
        let name = header.name.to_lowercase();
        if FORWARDED.contains(&name.as_str()) {
            request = request.with_header(&name, &header.value);
        }
    }
    let response = state.http.send(request).await?;
    match response.status {
        404 => Err(SourceError::NotFound("subtitle".into()).into()),
        status if !(200..300).contains(&status) => {
            Err(SourceError::Unavailable(format!("subtitle returned HTTP {status}")).into())
        }
        _ => Ok(read_cues(&response.body)),
    }
}

pub async fn cues<C: MetadataCatalog>(
    state: &AppState<C>,
    url: &str,
    headers: &[HeaderDto],
    language: Option<&str>,
    position_ms: u64,
    translate: bool,
) -> Result<CuePlanDto, BridgeError> {
    let original = download(state, url, headers).await?;
    Ok(plan(state, original, language, position_ms, translate).await)
}

pub fn cleaned(lines: &[CueDto]) -> Vec<Cue> {
    lines
        .iter()
        .filter_map(|line| Cue::written(line.start_ms, line.end_ms, &line.text))
        .collect()
}

pub async fn plan<C: MetadataCatalog>(
    state: &AppState<C>,
    original: Vec<Cue>,
    language: Option<&str>,
    position_ms: u64,
    translate: bool,
) -> CuePlanDto {
    if !translate {
        return CuePlanDto::plain(&original);
    }
    let target = state.settings.get().translation;
    let Some(route) = LanguageRoute::new(language, target) else {
        return CuePlanDto::plain(&original);
    };
    if route.needs_no_translation() || original.is_empty() {
        return CuePlanDto::plain(&original);
    }
    let outcome = TranslateCues::new(state.translator.clone())
        .execute(original, &route, position_ms)
        .await;
    CuePlanDto {
        cues: outcome.cues.iter().map(CueDto::from).collect(),
        translated: outcome.translated,
        failed: outcome.failed,
        retry_at_secs: if outcome.failed {
            state.translation_health.paused_until()
        } else {
            None
        },
    }
}
