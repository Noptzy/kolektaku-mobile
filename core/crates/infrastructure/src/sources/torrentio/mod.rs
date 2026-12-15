mod streams;

use std::sync::Arc;

use application::ports::{BoxFuture, TorrentIndex, TorrentQuery};
use domain::error::SourceError;
use domain::torrent::TorrentRelease;

use crate::catalog::anizip::kitsu_id;
use crate::config::Defaults;
use crate::http::{HttpClient, HttpRequest};
pub use streams::{parse_streams, seeders_in, size_in};

pub const TORRENTIO_ID: &str = "torrentio";

pub const DEFAULTS: Defaults = Defaults {
    id: TORRENTIO_ID,
    base_url: "https://torrentio.strem.fun/providers=yts,eztv,rarbg,1337x,ext,thepiratebay,kickasstorrents,torrentgalaxy,magnetdl,horriblesubs,nyaasi,tokyotosho,anidex,nekobt%7Cqualityfilter=scr,cam%7Climit=1",
    api_url: None,
    priority: 3,
    allowed_hosts: &["torrentio.strem.fun"],
    doh: true,
};

pub fn stream_url(base_url: &str, kitsu: u64, episode: u32, movie: bool) -> String {
    if movie {
        format!("{base_url}/stream/movie/kitsu:{kitsu}.json")
    } else {
        format!("{base_url}/stream/series/kitsu:{kitsu}:{episode}.json")
    }
}

pub struct TorrentioIndex {
    http: Arc<dyn HttpClient>,
    base_url: String,
}

impl TorrentioIndex {
    pub fn new(http: Arc<dyn HttpClient>, base_url: &str) -> Self {
        Self {
            http,
            base_url: base_url.trim_end_matches('/').to_string(),
        }
    }

    async fn streams(&self, url: String) -> Result<Vec<TorrentRelease>, SourceError> {
        let response = self.http.send(HttpRequest::get(url)).await?;
        if !response.is_success() {
            return Err(SourceError::Unavailable(format!(
                "index answered {}",
                response.status
            )));
        }
        parse_streams(TORRENTIO_ID, &response.body)
            .ok_or_else(|| SourceError::MarkupChanged("stream index answer changed".into()))
    }

    async fn find(&self, query: TorrentQuery) -> Result<Vec<TorrentRelease>, SourceError> {
        let Some(id) = query.catalog_id else {
            return Ok(Vec::new());
        };
        let Some(kitsu) = kitsu_id(self.http.as_ref(), id).await? else {
            return Ok(Vec::new());
        };
        let series = stream_url(&self.base_url, kitsu, query.episode, false);
        let found = self.streams(series).await?;
        if !found.is_empty() || query.episode != 1 {
            return Ok(found);
        }
        self.streams(stream_url(&self.base_url, kitsu, 1, true))
            .await
    }
}

impl TorrentIndex for TorrentioIndex {
    fn id(&self) -> &str {
        TORRENTIO_ID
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
