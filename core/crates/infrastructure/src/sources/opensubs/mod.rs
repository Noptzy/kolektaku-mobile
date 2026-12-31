mod languages;
mod list;

use std::sync::Arc;

use application::ports::{BoxFuture, SubtitleLibrary};
use domain::film::FilmSpot;
use domain::stream::SubtitleTrack;

use crate::config::{Defaults, SourceSettings};
use crate::http::{HttpClient, HttpRequest};
use list::parse_versions;

pub const DEFAULTS: Defaults = Defaults {
    id: "opensubs",
    base_url: "https://opensubtitles-v3.strem.io",
    api_url: None,
    priority: 9,
    allowed_hosts: &["opensubtitles-v3.strem.io"],
    doh: false,
};

pub struct OpenSubs {
    http: Arc<dyn HttpClient>,
    settings: SourceSettings,
}

fn is_title_id(id: &str) -> bool {
    id.strip_prefix("tt")
        .is_some_and(|rest| !rest.is_empty() && rest.bytes().all(|one| one.is_ascii_digit()))
}

impl OpenSubs {
    pub fn new(http: Arc<dyn HttpClient>, settings: SourceSettings) -> Self {
        Self { http, settings }
    }

    fn address(&self, title_id: &str, spot: Option<FilmSpot>) -> Option<String> {
        if !self.settings.enabled || !is_title_id(title_id) {
            return None;
        }
        let base = self.settings.base_url.trim_end_matches('/');
        Some(match spot {
            Some(FilmSpot { season, episode }) => {
                format!("{base}/subtitles/series/{title_id}:{season}:{episode}.json")
            }
            None => format!("{base}/subtitles/movie/{title_id}.json"),
        })
    }
}

impl SubtitleLibrary for OpenSubs {
    fn versions<'a>(
        &'a self,
        title_id: &'a str,
        spot: Option<FilmSpot>,
    ) -> BoxFuture<'a, Vec<SubtitleTrack>> {
        Box::pin(async move {
            let Some(url) = self.address(title_id, spot) else {
                return Vec::new();
            };
            match self.http.send(HttpRequest::get(url)).await {
                Ok(answer) if answer.is_success() => parse_versions(&answer.body),
                _ => Vec::new(),
            }
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::http::{FakeHttp, HttpResponse};

    fn library(settings: SourceSettings) -> OpenSubs {
        let body = r#"{"subtitles":[{"url":"https://subs5.strem.io/1","lang":"ind"}]}"#;
        let http = FakeHttp::always(HttpResponse::new(200, body));
        OpenSubs::new(Arc::new(http), settings)
    }

    #[test]
    fn a_film_and_an_episode_have_their_own_address() {
        let library = library(DEFAULTS.settings());
        let spot = FilmSpot {
            season: 1,
            episode: 2,
        };
        assert!(
            library
                .address("tt1", None)
                .unwrap()
                .ends_with("/subtitles/movie/tt1.json")
        );
        assert!(
            library
                .address("tt1", Some(spot))
                .unwrap()
                .ends_with("/subtitles/series/tt1:1:2.json")
        );
        assert!(library.address("tt1/../x", None).is_none());
    }

    #[tokio::test]
    async fn versions_are_read_unless_switched_off() {
        assert_eq!(
            library(DEFAULTS.settings())
                .versions("tt1", None)
                .await
                .len(),
            1
        );
        let mut off = DEFAULTS.settings();
        off.enabled = false;
        assert!(library(off).versions("tt1", None).await.is_empty());
    }
}
