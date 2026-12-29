use std::sync::Arc;

use domain::error::SourceError;

use super::mapper::{MalAnime, map_anime};
use super::schema::{DETAIL_FIELDS, RawAnime};
use crate::catalog::answer::{missing_key, read_answer, switched_off};
use crate::config::{CatalogKeys, CatalogService, SourceSettings};
use crate::http::{HttpClient, HttpRequest};

const SERVICE: CatalogService = CatalogService::Mal;
const KEY_HEADER: &str = "x-mal-client-id";
const KNOWN_ANIME: u64 = 1;

pub struct MalClient {
    http: Arc<dyn HttpClient>,
    keys: Arc<CatalogKeys>,
    settings: SourceSettings,
}

impl MalClient {
    pub fn new(
        http: Arc<dyn HttpClient>,
        keys: Arc<CatalogKeys>,
        settings: SourceSettings,
    ) -> Self {
        Self {
            http,
            keys,
            settings,
        }
    }

    pub fn is_on(&self) -> bool {
        self.settings.enabled && self.keys.is_set(SERVICE)
    }

    async fn ask(&self, id: u64, key: &str) -> Result<RawAnime, SourceError> {
        let base = self.settings.base_url.trim_end_matches('/');
        let request = HttpRequest::get(format!("{base}/v2/anime/{id}?fields={DETAIL_FIELDS}"))
            .with_header("accept", "application/json")
            .with_header(KEY_HEADER, key);
        read_answer(SERVICE, &self.http.send(request).await?)
    }

    pub async fn check_key(&self, key: &str) -> Result<(), SourceError> {
        self.ask(KNOWN_ANIME, key).await.map(|_| ())
    }

    pub async fn anime(&self, id: u64) -> Result<MalAnime, SourceError> {
        if !self.settings.enabled {
            return Err(switched_off(SERVICE));
        }
        let key = self.keys.get(SERVICE).ok_or_else(|| missing_key(SERVICE))?;
        Ok(map_anime(self.ask(id, &key).await?))
    }
}
