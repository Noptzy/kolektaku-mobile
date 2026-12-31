use std::sync::Arc;

use application::ports::{BoxFuture, FilmPlayer};
use domain::error::SourceError;
use domain::film::FilmTarget;
use domain::stream::{EmbedPlayback, SubtitleTrack};
use serde::Deserialize;

use super::page::embed_page;
use super::subtitles::parse_subtitles;
use super::urls::{availability_url, subtitles_url};
use crate::config::SourceSettings;
use crate::http::{HttpClient, HttpRequest};

const SUBTITLE_TRIES: usize = 3;

#[derive(Debug, Deserialize)]
struct RawAvailability {
    available: bool,
    imdb: Option<String>,
    quality: Option<String>,
}

pub struct BeamcubePlayer {
    http: Arc<dyn HttpClient>,
    settings: SourceSettings,
}

impl BeamcubePlayer {
    pub fn new(http: Arc<dyn HttpClient>, settings: SourceSettings) -> Self {
        Self { http, settings }
    }

    fn base(&self) -> &str {
        self.settings.base_url.trim_end_matches('/')
    }

    async fn availability(&self, target: FilmTarget) -> Result<RawAvailability, SourceError> {
        let url = availability_url(self.base(), target);
        let response = self.http.send(HttpRequest::get(url)).await?;
        if response.status != 404 && !response.is_success() {
            return Err(SourceError::Unavailable(format!(
                "film player answered {}",
                response.status
            )));
        }
        serde_json::from_str(&response.body)
            .map_err(|_| SourceError::MarkupChanged("film availability changed".into()))
    }

    async fn tracks(&self, target: FilmTarget, imdb: Option<&str>) -> Vec<SubtitleTrack> {
        let Some(imdb) = imdb.filter(|id| id.chars().all(|sign| sign.is_ascii_alphanumeric()))
        else {
            return Vec::new();
        };
        let url = subtitles_url(self.base(), imdb, target);
        for _ in 0..SUBTITLE_TRIES {
            match self.http.send(HttpRequest::get(url.clone())).await {
                Ok(response) if response.is_success() => {
                    return parse_subtitles(&response.body, self.base());
                }
                _ => {}
            }
        }
        Vec::new()
    }

    async fn playback(&self, target: FilmTarget) -> Result<EmbedPlayback, SourceError> {
        if !self.settings.enabled {
            return Err(SourceError::Unavailable("film player is off".into()));
        }
        let known = self.availability(target).await?;
        if !known.available || known.quality.is_none() {
            return Err(SourceError::NotFound("film".into()));
        }
        let page = embed_page(self.base(), target)
            .ok_or_else(|| SourceError::Unavailable("film player address".into()))?;
        Ok(EmbedPlayback {
            page,
            subtitles: self.tracks(target, known.imdb.as_deref()).await,
        })
    }
}

impl FilmPlayer for BeamcubePlayer {
    fn open(&self, target: FilmTarget) -> BoxFuture<'_, Result<EmbedPlayback, SourceError>> {
        Box::pin(self.playback(target))
    }

    fn subtitles(&self, target: FilmTarget) -> BoxFuture<'_, Vec<SubtitleTrack>> {
        Box::pin(async move {
            if !self.settings.enabled {
                return Vec::new();
            }
            match self.availability(target).await {
                Ok(known) => self.tracks(target, known.imdb.as_deref()).await,
                Err(_) => Vec::new(),
            }
        })
    }
}
