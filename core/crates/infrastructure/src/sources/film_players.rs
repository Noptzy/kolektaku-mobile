use std::sync::Arc;

use application::ports::{AnimePlayer, FilmPlayer, SubtitleLibrary};

use super::anipm::{self, AnipmPlayer};
use super::beamcube::{self, BeamcubePlayer};
use super::cinesrc::{self, CinesrcPlayer};
use super::opensubs::{self, OpenSubs};
use crate::config::{Defaults, SourceSettings};
use crate::http::HttpClient;

pub fn film_defaults() -> Vec<Defaults> {
    vec![
        beamcube::DEFAULTS,
        cinesrc::DEFAULTS,
        anipm::DEFAULTS,
        opensubs::DEFAULTS,
    ]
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
    let beamcube = chosen(settings, beamcube::DEFAULTS);
    let cinesrc = chosen(settings, cinesrc::DEFAULTS);
    let mut players: Vec<(u8, Arc<dyn FilmPlayer>)> = vec![
        (
            beamcube.priority,
            Arc::new(BeamcubePlayer::new(http.clone(), beamcube)),
        ),
        (
            cinesrc.priority,
            Arc::new(CinesrcPlayer::new(http.clone(), cinesrc)),
        ),
    ];
    players.sort_by_key(|(priority, _)| *priority);
    players.into_iter().map(|(_, player)| player).collect()
}

pub fn anime_player(settings: &[SourceSettings]) -> Arc<dyn AnimePlayer> {
    Arc::new(AnipmPlayer::new(chosen(settings, anipm::DEFAULTS)))
}

pub fn subtitle_library(
    http: &Arc<dyn HttpClient>,
    settings: &[SourceSettings],
) -> Arc<dyn SubtitleLibrary> {
    Arc::new(OpenSubs::new(
        http.clone(),
        chosen(settings, opensubs::DEFAULTS),
    ))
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

    async fn first_host(settings: &[SourceSettings]) -> String {
        let answer = r#"{"available":true,"quality":"4K"}"#;
        let http: Arc<dyn HttpClient> = Arc::new(FakeHttp::always(HttpResponse::new(200, answer)));
        let target = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        let first = film_players(&http, settings).remove(0);
        first.open(target).await.unwrap().page.allowed_hosts[0].clone()
    }

    #[tokio::test]
    async fn the_player_with_the_lowest_priority_goes_first() {
        assert_eq!(first_host(&[]).await, "embed.beamcube.top");
        let remote =
            RemoteConfig::parse(r#"{"sources":[{"id":"beamcube","priority":9}]}"#).unwrap();
        let settings = merge(&film_defaults(), Some(&remote)).settings;
        assert_eq!(first_host(&settings).await, "cinesrc.st");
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
