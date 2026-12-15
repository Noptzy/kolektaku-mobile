mod feed;

use std::sync::Arc;

use application::ports::{BoxFuture, TorrentIndex, TorrentQuery};
use domain::error::SourceError;
use domain::torrent::TorrentRelease;
use url::form_urlencoded::byte_serialize;

use crate::config::Defaults;
use crate::http::{HttpClient, HttpRequest};
use feed::{ENGLISH_TRANSLATED, parse_feed};

pub const NYAA_ID: &str = "nyaa";
const TITLES_ASKED: usize = 2;

pub const DEFAULTS: Defaults = Defaults {
    id: NYAA_ID,
    base_url: "https://nyaa.si",
    api_url: None,
    priority: 2,
    allowed_hosts: &["nyaa.si"],
    doh: true,
};

pub struct NyaaIndex {
    http: Arc<dyn HttpClient>,
    base_url: String,
}

impl NyaaIndex {
    pub fn new(http: Arc<dyn HttpClient>, base_url: &str) -> Self {
        Self {
            http,
            base_url: base_url.trim_end_matches('/').to_string(),
        }
    }

    pub fn search_url(&self, title: &str, episode: u32) -> String {
        let words = format!("{title} {episode:02}");
        let query: String = byte_serialize(words.as_bytes()).collect();
        format!(
            "{}/?page=rss&q={query}&c={ENGLISH_TRANSLATED}&f=0",
            self.base_url
        )
    }

    async fn search(&self, title: &str, episode: u32) -> Result<Vec<TorrentRelease>, SourceError> {
        let response = self
            .http
            .send(HttpRequest::get(self.search_url(title, episode)))
            .await?;
        if !response.is_success() {
            return Err(SourceError::Unavailable(format!(
                "index answered {}",
                response.status
            )));
        }
        parse_feed(&response.body)
            .ok_or_else(|| SourceError::MarkupChanged("release feed changed".into()))
    }

    async fn find(&self, query: TorrentQuery) -> Result<Vec<TorrentRelease>, SourceError> {
        let mut found: Vec<TorrentRelease> = Vec::new();
        let mut failure = None;
        for title in query.titles.iter().take(TITLES_ASKED) {
            match self.search(title, query.episode).await {
                Ok(releases) => {
                    for release in releases {
                        if !found
                            .iter()
                            .any(|known| known.info_hash == release.info_hash)
                        {
                            found.push(release);
                        }
                    }
                }
                Err(error) => {
                    failure.get_or_insert(error);
                }
            }
        }
        match failure {
            Some(error) if found.is_empty() => Err(error),
            _ => Ok(found),
        }
    }
}

impl TorrentIndex for NyaaIndex {
    fn id(&self) -> &str {
        NYAA_ID
    }

    fn releases(
        &self,
        query: TorrentQuery,
    ) -> BoxFuture<'_, Result<Vec<TorrentRelease>, SourceError>> {
        Box::pin(self.find(query))
    }
}

#[cfg(test)]
mod tests;
