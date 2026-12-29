use std::sync::Arc;

use application::ports::{AnimePlayer, FilmPlayer};

use super::anipm::{self, AnipmPlayer};
use super::beamcube::{self, BeamcubePlayer};
use super::cinesrc::{self, CinesrcPlayer};
use crate::config::{Defaults, SourceSettings};
use crate::http::HttpClient;

pub fn film_defaults() -> Vec<Defaults> {
    vec![beamcube::DEFAULTS, cinesrc::DEFAULTS, anipm::DEFAULTS]
}

fn chosen(settings: &[SourceSettings], defaults: Defaults) -> SourceSettings {
    settings
        .iter()
        .find(|setting| setting.id == defaults.id)
        .cloned()
        .unwrap_or_else(|| defaults.settings())
}

pub fn film_players(
    http: &Arc<dyn HttpClient>,
    settings: &[SourceSettings],
) -> Vec<Arc<dyn FilmPlayer>> {
    let own = chosen(settings, beamcube::DEFAULTS);
    let spare = chosen(settings, cinesrc::DEFAULTS);
    vec![
        Arc::new(BeamcubePlayer::new(http.clone(), own)),
        Arc::new(CinesrcPlayer::new(spare)),
    ]
}

pub fn anime_player(settings: &[SourceSettings]) -> Arc<dyn AnimePlayer> {
    Arc::new(AnipmPlayer::new(chosen(settings, anipm::DEFAULTS)))
}

#[cfg(test)]
mod tests {
    use domain::error::SourceError;
    use domain::film::{FilmRef, FilmTarget};
    use domain::stream::AnimeTarget;

    use super::*;
    use crate::config::{RemoteConfig, host_allowed, merge};
    use crate::http::{FakeHttp, HttpResponse};

    #[test]
    fn every_player_only_accepts_its_own_host() {
        for defaults in film_defaults() {
            assert!(host_allowed(defaults.allowed_hosts, defaults.base_url));
            assert!(!host_allowed(defaults.allowed_hosts, "https://evil.test"));
        }
    }

    #[tokio::test]
    async fn the_remote_file_can_switch_players_off() {
        let remote = RemoteConfig::parse(
            r#"{"sources":[{"id":"beamcube","enabled":false},{"id":"cinesrc","enabled":false},
            {"id":"anipm","enabled":false}]}"#,
        )
        .unwrap();
        let settings = merge(&film_defaults(), Some(&remote)).settings;
        let http: Arc<dyn HttpClient> = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
        let target = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        for player in film_players(&http, &settings) {
            let answer = player.open(target).await;
            assert!(matches!(answer, Err(SourceError::Unavailable(_))));
        }
        let episode = AnimeTarget::new(1, 1.0, false).unwrap();
        let answer = anime_player(&settings).open(episode);
        assert!(matches!(answer, Err(SourceError::Unavailable(_))));
    }
}
