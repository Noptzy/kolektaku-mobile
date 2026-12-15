use std::sync::Arc;

use application::ports::TorrentIndex;

use super::nyaa::{self, NyaaIndex};
use super::seadex::{self, SeadexIndex};
use crate::config::{Defaults, SourceSettings};
use crate::http::HttpClient;

pub fn torrent_defaults() -> Vec<Defaults> {
    vec![seadex::DEFAULTS, nyaa::DEFAULTS]
}

pub fn torrent_indexes(
    http: &Arc<dyn HttpClient>,
    settings: &[SourceSettings],
) -> Vec<Arc<dyn TorrentIndex>> {
    let mut indexes: Vec<Arc<dyn TorrentIndex>> = Vec::new();
    for setting in settings.iter().filter(|setting| setting.enabled) {
        if setting.id == seadex::SEADEX_ID {
            indexes.push(Arc::new(SeadexIndex::new(http.clone(), &setting.base_url)));
        } else if setting.id == nyaa::NYAA_ID {
            indexes.push(Arc::new(NyaaIndex::new(http.clone(), &setting.base_url)));
        }
    }
    indexes
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use super::{torrent_defaults, torrent_indexes};
    use crate::config::merge;
    use crate::http::{FakeHttp, HttpClient, HttpResponse};

    #[test]
    fn the_best_release_index_comes_before_the_general_one() {
        let http: Arc<dyn HttpClient> = Arc::new(FakeHttp::always(HttpResponse::new(200, "")));
        let settings = merge(&torrent_defaults(), None).settings;
        let ids: Vec<String> = torrent_indexes(&http, &settings)
            .iter()
            .map(|index| index.id().to_string())
            .collect();
        assert_eq!(ids, ["seadex", "nyaa"]);
        let mut off = settings.clone();
        off[1].enabled = false;
        assert_eq!(torrent_indexes(&http, &off).len(), 1);
    }

    #[test]
    fn only_the_general_index_needs_doh() {
        let flagged: Vec<&str> = torrent_defaults()
            .into_iter()
            .filter(|defaults| defaults.doh)
            .map(|defaults| defaults.id)
            .collect();
        assert_eq!(flagged, ["nyaa"]);
    }
}
