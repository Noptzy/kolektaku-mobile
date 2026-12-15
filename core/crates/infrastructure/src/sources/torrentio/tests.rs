use std::sync::Arc;

use application::ports::{TorrentIndex, TorrentQuery};

use super::{TorrentioIndex, stream_url};
use crate::fixtures;
use crate::http::{FakeHttp, HttpResponse};

fn query(id: Option<u64>, episode: u32) -> TorrentQuery {
    TorrentQuery {
        catalog_id: id,
        titles: vec!["Sousou no Frieren".into()],
        episode,
    }
}

#[test]
fn series_and_movies_are_asked_by_their_kitsu_id() {
    assert_eq!(
        stream_url("https://t.test/x", 46474, 3, false),
        "https://t.test/x/stream/series/kitsu:46474:3.json"
    );
    assert_eq!(
        stream_url("https://t.test/x", 46474, 1, true),
        "https://t.test/x/stream/movie/kitsu:46474.json"
    );
}

#[tokio::test]
async fn the_catalog_id_is_mapped_to_kitsu_before_asking_for_streams() {
    let http = Arc::new(FakeHttp::scripted(vec![
        Ok(HttpResponse::new(
            200,
            fixtures::read("anizip", "mappings.json"),
        )),
        Ok(HttpResponse::new(
            200,
            fixtures::read("torrentio", "streams.json"),
        )),
    ]));
    let index = TorrentioIndex::new(http.clone(), "https://t.test/x/");
    let releases = index.releases(query(Some(154_587), 1)).await.unwrap();
    assert_eq!(releases.len(), 3);
    let asked = http.requests();
    assert!(asked[0].url.ends_with("anilist_id=154587"));
    assert_eq!(
        asked[1].url,
        "https://t.test/x/stream/series/kitsu:46474:1.json"
    );
}

#[tokio::test]
async fn without_a_catalog_id_nothing_is_asked() {
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, "")));
    let index = TorrentioIndex::new(http.clone(), "https://t.test");
    assert!(index.releases(query(None, 1)).await.unwrap().is_empty());
    assert!(http.requests().is_empty());
}
