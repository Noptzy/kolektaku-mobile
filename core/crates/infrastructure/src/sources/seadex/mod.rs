mod entries;

use std::sync::Arc;

use application::ports::{BoxFuture, TorrentIndex, TorrentQuery};
use domain::error::SourceError;
use domain::torrent::TorrentRelease;

use crate::config::Defaults;
use crate::http::{HttpClient, HttpRequest};
use entries::parse_entries;

pub const SEADEX_ID: &str = "seadex";

pub const DEFAULTS: Defaults = Defaults {
    id: SEADEX_ID,
    base_url: "https://releases.moe",
    api_url: None,
    priority: 1,
    allowed_hosts: &["releases.moe", "seadex.moe"],
    doh: false,
};

pub struct SeadexIndex {
    http: Arc<dyn HttpClient>,
    base_url: String,
}

impl SeadexIndex {
    pub fn new(http: Arc<dyn HttpClient>, base_url: &str) -> Self {
        Self {
            http,
            base_url: base_url.trim_end_matches('/').to_string(),
        }
    }

    async fn find(&self, query: TorrentQuery) -> Result<Vec<TorrentRelease>, SourceError> {
        let Some(id) = query.catalog_id else {
            return Ok(Vec::new());
        };
        let url = format!(
            "{}/api/collections/entries/records?filter=alID%3D{id}&expand=trs&perPage=1",
            self.base_url
        );
        let response = self.http.send(HttpRequest::get(url)).await?;
        if !response.is_success() {
            return Err(SourceError::Unavailable(format!(
                "index answered {}",
                response.status
            )));
        }
        parse_entries(&response.body)
            .ok_or_else(|| SourceError::MarkupChanged("release index answer changed".into()))
    }
}

impl TorrentIndex for SeadexIndex {
    fn id(&self) -> &str {
        SEADEX_ID
    }

    fn releases(
        &self,
        query: TorrentQuery,
    ) -> BoxFuture<'_, Result<Vec<TorrentRelease>, SourceError>> {
        Box::pin(self.find(query))
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use application::ports::{TorrentIndex, TorrentQuery};
    use domain::error::SourceError;

    use super::SeadexIndex;
    use crate::http::{FakeHttp, HttpResponse};

    fn query(id: Option<u64>) -> TorrentQuery {
        TorrentQuery {
            catalog_id: id,
            titles: vec!["Frieren".into()],
            episode: 1,
        }
    }

    #[tokio::test]
    async fn the_index_is_searched_by_catalog_id() {
        let body = include_str!("../../../fixtures/seadex/entry.json");
        let http = Arc::new(FakeHttp::always(HttpResponse::new(200, body)));
        let index = SeadexIndex::new(http.clone(), "https://releases.moe/");
        let found = index.releases(query(Some(154_587))).await.unwrap();
        assert_eq!(found.len(), 4);
        assert!(
            http.requests()[0]
                .url
                .contains("filter=alID%3D154587&expand=trs")
        );
        assert!(index.releases(query(None)).await.unwrap().is_empty());
        assert_eq!(http.requests().len(), 1);
    }

    #[tokio::test]
    async fn a_changed_answer_is_reported() {
        let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "<html>")));
        let outcome = SeadexIndex::new(http, "https://releases.moe")
            .releases(query(Some(1)))
            .await;
        assert!(matches!(outcome, Err(SourceError::MarkupChanged(_))));
    }
}
