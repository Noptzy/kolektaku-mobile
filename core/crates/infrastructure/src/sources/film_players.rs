use std::sync::Arc;

use application::ports::FilmPlayer;

use super::beamcube::{self, BeamcubePlayer};
use crate::config::{Defaults, SourceSettings};
use crate::http::HttpClient;

pub fn film_defaults() -> Vec<Defaults> {
    vec![beamcube::DEFAULTS]
}

pub fn film_player(http: &Arc<dyn HttpClient>, settings: &[SourceSettings]) -> Arc<dyn FilmPlayer> {
    let chosen = settings
        .iter()
        .find(|setting| setting.id == beamcube::BEAMCUBE_ID)
        .cloned()
        .unwrap_or_else(|| beamcube::DEFAULTS.settings());
    Arc::new(BeamcubePlayer::new(http.clone(), chosen))
}

#[cfg(test)]
mod tests {
    use domain::error::SourceError;
    use domain::film::{FilmRef, FilmTarget};

    use super::*;
    use crate::config::{RemoteConfig, host_allowed, merge};
    use crate::http::{FakeHttp, HttpResponse};

    #[test]
    fn the_film_player_only_accepts_its_own_host() {
        for defaults in film_defaults() {
            assert!(host_allowed(defaults.allowed_hosts, defaults.base_url));
            assert!(!host_allowed(defaults.allowed_hosts, "https://evil.test"));
        }
    }

    #[tokio::test]
    async fn the_remote_file_can_switch_films_off() {
        let remote =
            RemoteConfig::parse(r#"{"sources":[{"id":"beamcube","enabled":false}]}"#).unwrap();
        let settings = merge(&film_defaults(), Some(&remote)).settings;
        let http: Arc<dyn HttpClient> = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
        let target = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        let answer = film_player(&http, &settings).open(target).await;
        assert!(matches!(answer, Err(SourceError::Unavailable(_))));
    }
}
