use std::sync::Arc;
use std::time::Duration;

use application::film::{OpenFilm, SubtitleVersions, distinct, on_every_timeline, title_id_in};
use application::ports::MetadataCatalog;
use application::streaming::Cue;
use domain::film::FilmTarget;
use infrastructure::http::{HttpClient, HttpRequest};
use tokio::task::JoinSet;
use tokio::time::timeout;

use super::subtitle::{cleaned, read_cues};
use crate::dto::cues::{CueDto, SubtitleVersionDto};
use crate::dto::films::FilmTargetDto;
use crate::dto::stream_extras::SubtitleDto;
use crate::error::BridgeError;
use crate::state::AppState;

const MOST_VERSIONS: usize = 6;
const MOST_GUIDES: usize = 15;
const MOST_TOLD: usize = 13;
const GUIDE_LANGUAGE: &str = "en";
const PATIENCE: Duration = Duration::from_secs(12);

async fn title_id<C: MetadataCatalog>(state: &AppState<C>, target: FilmTarget) -> Option<String> {
    title_id_in(&state.films.film(target.reference).await.ok()?)
}

pub async fn subtitles<C: MetadataCatalog>(
    state: &AppState<C>,
    target: FilmTargetDto,
) -> Result<Vec<SubtitleDto>, BridgeError> {
    let target = FilmTarget::try_from(target)?;
    let players = OpenFilm::new(state.film_players.clone());
    let library = SubtitleVersions::new(state.subtitle_library.clone());
    let outside = async {
        match title_id(state, target).await {
            Some(id) => library.one_per_language(&id, target.spot).await,
            None => Vec::new(),
        }
    };
    let (mut found, outside) = tokio::join!(players.subtitles(target), outside);
    for track in outside {
        if found.iter().all(|one| one.language != track.language) {
            found.push(track);
        }
    }
    Ok(found.iter().map(Into::into).collect())
}

async fn read_all(http: &Arc<dyn HttpClient>, urls: Vec<String>) -> Vec<Vec<Cue>> {
    let mut tasks = JoinSet::new();
    for (place, url) in urls.into_iter().enumerate() {
        let http = http.clone();
        tasks.spawn(async move {
            let answer = timeout(PATIENCE, http.send(HttpRequest::get(url))).await;
            let lines = answer
                .ok()
                .and_then(Result::ok)
                .filter(|answer| answer.is_success())
                .map(|answer| read_cues(&answer.body))
                .unwrap_or_default();
            (place, lines)
        });
    }
    let mut read = tasks.join_all().await;
    read.sort_by_key(|(place, _)| *place);
    read.into_iter().map(|(_, lines)| lines).collect()
}

pub async fn versions<C: MetadataCatalog>(
    state: &AppState<C>,
    target: FilmTargetDto,
    language: &str,
    shown: &[CueDto],
) -> Result<Vec<SubtitleVersionDto>, BridgeError> {
    let target = FilmTarget::try_from(target)?;
    let Some(id) = title_id(state, target).await else {
        return Ok(Vec::new());
    };
    let library = SubtitleVersions::new(state.subtitle_library.clone());
    let own = library
        .in_language(&id, target.spot, language, MOST_VERSIONS)
        .await;
    let guides = if language == GUIDE_LANGUAGE {
        Vec::new()
    } else {
        library
            .in_language(&id, target.spot, GUIDE_LANGUAGE, MOST_GUIDES)
            .await
    };
    let count = own.len();
    let urls = own.into_iter().chain(guides).map(|track| track.url);
    let mut read = read_all(&state.http, urls.collect()).await;
    let guides = read.split_off(count);
    read.insert(0, cleaned(shown));
    let told = tokio::task::spawn_blocking(move || {
        on_every_timeline(distinct(read), distinct(guides), MOST_TOLD)
    });
    let told = told.await.unwrap_or_default();
    Ok(told
        .iter()
        .map(|lines| SubtitleVersionDto::from(lines.as_slice()))
        .collect())
}
