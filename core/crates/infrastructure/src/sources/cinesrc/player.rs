use std::sync::Arc;

use application::ports::{BoxFuture, FilmPlayer};
use domain::error::SourceError;
use domain::film::{FilmKind, FilmTarget};
use domain::stream::{EmbedPlayback, SubtitleTrack};

use super::subtitles::{parse_subtitles, search_body};
use crate::config::SourceSettings;
use crate::http::{HttpClient, HttpRequest};
use crate::sources::embed::{PageParts, embed_page};

const TEMPLATE: &str = include_str!("page.html");
const FRAME_SCRIPT: &str = concat!(
    include_str!("../embed/voice.js"),
    "\n",
    include_str!("../embed/scout.js"),
    "\n",
    include_str!("../embed/hear.js"),
    "\n",
    include_str!("lines.js"),
    "\n",
    include_str!("frame.js")
);
const OPTIONS: &str = "autoplay=true&autonext=false&continueprompt=false";

fn address(base: &str, target: FilmTarget) -> String {
    let id = target.reference.id;
    let base = base.trim_end_matches('/');
    match (target.reference.kind, target.spot) {
        (FilmKind::Series, Some(spot)) => format!(
            "{base}/embed/tv/{id}?s={}&e={}&{OPTIONS}",
            spot.season, spot.episode
        ),
        _ => format!("{base}/embed/movie/{id}?{OPTIONS}"),
    }
}

pub struct CinesrcPlayer {
    http: Arc<dyn HttpClient>,
    settings: SourceSettings,
}

impl CinesrcPlayer {
    pub fn new(http: Arc<dyn HttpClient>, settings: SourceSettings) -> Self {
        Self { http, settings }
    }

    fn playback(&self, target: FilmTarget) -> Result<EmbedPlayback, SourceError> {
        if !self.settings.enabled {
            return Err(SourceError::Unavailable("film player is off".into()));
        }
        let page = embed_page(&PageParts {
            template: TEMPLATE,
            frame_script: FRAME_SCRIPT,
            base_url: &self.settings.base_url,
            address: &address(&self.settings.base_url, target),
            inner_hosts: &[],
        })
        .ok_or_else(|| SourceError::Unavailable("film player address".into()))?;
        Ok(EmbedPlayback {
            page,
            subtitles: Vec::new(),
        })
    }
}

impl FilmPlayer for CinesrcPlayer {
    fn open(&self, target: FilmTarget) -> BoxFuture<'_, Result<EmbedPlayback, SourceError>> {
        let answer = self.playback(target);
        Box::pin(async move { answer })
    }

    fn subtitles(&self, target: FilmTarget) -> BoxFuture<'_, Vec<SubtitleTrack>> {
        Box::pin(async move {
            if !self.settings.enabled {
                return Vec::new();
            }
            let base = self.settings.base_url.trim_end_matches('/');
            let url = format!("{base}/api/subtitles/search");
            let request = HttpRequest::post_json(url, search_body(target));
            match self.http.send(request).await {
                Ok(answer) if answer.is_success() => parse_subtitles(&answer.body),
                _ => Vec::new(),
            }
        })
    }
}

#[cfg(test)]
mod tests {
    use domain::film::{FilmRef, FilmSpot};

    use super::*;
    use crate::http::{FakeHttp, HttpResponse};
    use crate::sources::cinesrc::DEFAULTS;

    fn player_with(settings: SourceSettings, answer: &str) -> CinesrcPlayer {
        let http = FakeHttp::always(HttpResponse::new(200, answer));
        CinesrcPlayer::new(Arc::new(http), settings)
    }

    fn player() -> CinesrcPlayer {
        player_with(DEFAULTS.settings(), "{}")
    }

    fn episode() -> FilmTarget {
        let spot = FilmSpot {
            season: 1,
            episode: 2,
        };
        FilmTarget::new(FilmRef::series(235_355), Some(spot)).unwrap()
    }

    #[tokio::test]
    async fn an_episode_is_addressed_by_its_season_and_number() {
        let page = player().open(episode()).await.unwrap().page;
        assert!(page.html.contains("/embed/tv/235355?s=1&e=2&autoplay=true"));
        assert_eq!(page.allowed_hosts, vec!["cinesrc.st"]);
        assert!(!page.html.contains("{{"));
    }

    #[tokio::test]
    async fn a_movie_is_addressed_by_its_number() {
        let movie = FilmTarget::new(FilmRef::movie(693_134), None).unwrap();
        let page = player().open(movie).await.unwrap().page;
        assert!(page.html.contains("/embed/movie/693134?autoplay=true"));
    }

    #[tokio::test]
    async fn the_page_offers_every_control_and_hides_the_rest() {
        let page = player().open(episode()).await.unwrap().page;
        for control in [
            "open:",
            "play:",
            "pause:",
            "seek:",
            "speed:",
            "quality:",
            "subtitle:",
            "follow:",
        ] {
            assert!(page.html.contains(control), "{control}");
        }
        assert!(page.html.contains("sandbox="));
        assert!(page.frame_script.contains("body *{visibility:hidden"));
    }

    #[tokio::test]
    async fn a_switched_off_player_is_refused() {
        let mut settings = DEFAULTS.settings();
        settings.enabled = false;
        let answer = player_with(settings, "{}").open(episode()).await;
        assert!(matches!(answer, Err(SourceError::Unavailable(_))));
    }

    #[tokio::test]
    async fn subtitles_are_known_without_opening_the_page() {
        let answer =
            r#"{"subtitles":[{"url":"https://s.test/1","language":"id","display":"Indonesian"}]}"#;
        let found = player_with(DEFAULTS.settings(), answer)
            .subtitles(episode())
            .await;
        assert_eq!(found[0].language.as_deref(), Some("id"));
        let mut off = DEFAULTS.settings();
        off.enabled = false;
        assert!(
            player_with(off, answer)
                .subtitles(episode())
                .await
                .is_empty()
        );
    }
}
