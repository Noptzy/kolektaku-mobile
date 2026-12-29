use std::sync::Arc;

use domain::error::SourceError;

use super::mal_api::{self, MalClient};
use super::tmdb::{self, TmdbClient};
use crate::config::{CatalogKeys, CatalogService, Defaults, SourceSettings, usable_key};
use crate::http::HttpClient;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum KeyVerdict {
    Accepted,
    Rejected,
    Unchecked,
}

pub fn catalog_defaults() -> Vec<Defaults> {
    vec![tmdb::DEFAULTS, mal_api::DEFAULTS]
}

fn settings_for(settings: &[SourceSettings], defaults: Defaults) -> SourceSettings {
    settings
        .iter()
        .find(|setting| setting.id == defaults.id)
        .cloned()
        .unwrap_or_else(|| defaults.settings())
}

#[derive(Clone)]
pub struct CatalogAccess {
    pub keys: Arc<CatalogKeys>,
    pub tmdb: Arc<TmdbClient>,
    pub mal: Arc<MalClient>,
}

impl CatalogAccess {
    pub fn new(
        tmdb_http: Arc<dyn HttpClient>,
        mal_http: Arc<dyn HttpClient>,
        settings: &[SourceSettings],
    ) -> Self {
        let keys = Arc::new(CatalogKeys::default());
        let tmdb_settings = settings_for(settings, tmdb::DEFAULTS);
        let mal_settings = settings_for(settings, mal_api::DEFAULTS);
        Self {
            tmdb: Arc::new(TmdbClient::new(tmdb_http, keys.clone(), tmdb_settings)),
            mal: Arc::new(MalClient::new(mal_http, keys.clone(), mal_settings)),
            keys,
        }
    }

    pub async fn try_key(&self, service: CatalogService, raw: &str) -> KeyVerdict {
        let Some(key) = usable_key(raw) else {
            return KeyVerdict::Rejected;
        };
        let answer = match service {
            CatalogService::Tmdb => self.tmdb.check_key(&key).await,
            CatalogService::Mal => self.mal.check_key(&key).await,
        };
        match answer {
            Ok(()) => KeyVerdict::Accepted,
            Err(SourceError::Unsupported(_)) => KeyVerdict::Rejected,
            Err(_) => KeyVerdict::Unchecked,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::config::{RemoteConfig, host_allowed, merge};
    use crate::http::{FakeHttp, HttpResponse};

    async fn verdict(status: u16, body: &str, key: &str) -> KeyVerdict {
        let http = Arc::new(FakeHttp::always(HttpResponse::new(status, body)));
        let access = CatalogAccess::new(http.clone(), http, &[]);
        access.try_key(CatalogService::Tmdb, key).await
    }

    #[tokio::test]
    async fn a_key_is_accepted_rejected_or_left_unchecked() {
        assert_eq!(verdict(200, "{}", "uji").await, KeyVerdict::Accepted);
        assert_eq!(verdict(401, "{}", "uji").await, KeyVerdict::Rejected);
        assert_eq!(verdict(503, "", "uji").await, KeyVerdict::Unchecked);
        assert_eq!(verdict(200, "{}", "dua kata").await, KeyVerdict::Rejected);
    }

    #[test]
    fn both_services_only_accept_their_own_host() {
        for defaults in catalog_defaults() {
            assert!(host_allowed(defaults.allowed_hosts, defaults.base_url));
            assert!(!host_allowed(defaults.allowed_hosts, "https://evil.test"));
        }
    }

    #[test]
    fn the_remote_file_can_switch_a_service_off_but_not_move_it() {
        let remote = RemoteConfig::parse(
            r#"{"sources":[{"id":"tmdb","enabled":false,"baseUrl":"https://evil.test"}]}"#,
        );
        let settings = merge(&catalog_defaults(), remote.as_ref()).settings;
        let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "{}")));
        let access = CatalogAccess::new(http.clone(), http, &settings);
        access.keys.set(CatalogService::Tmdb, Some("uji"));
        access.keys.set(CatalogService::Mal, Some("uji"));
        assert!(!access.tmdb.is_on());
        assert!(access.mal.is_on());
        assert_eq!(settings[0].base_url, tmdb::DEFAULTS.base_url);
    }
}
