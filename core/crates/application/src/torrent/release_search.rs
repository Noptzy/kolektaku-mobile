use std::sync::Arc;

use domain::error::SourceError;

use super::pick_release::{PickRules, PickedRelease, pick_releases};
use crate::ports::{TorrentIndex, TorrentQuery};

pub async fn find_releases(
    indexes: &[Arc<dyn TorrentIndex>],
    query: &TorrentQuery,
    rules: &PickRules,
) -> Result<Vec<PickedRelease>, SourceError> {
    let mut failure = None;
    for index in indexes {
        match index.releases(query.clone()).await {
            Ok(releases) => {
                let picked = pick_releases(releases, rules);
                if !picked.is_empty() {
                    return Ok(picked);
                }
            }
            Err(error) => {
                failure.get_or_insert(error);
            }
        }
    }
    match failure {
        Some(error) => Err(error),
        None => Ok(Vec::new()),
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex};

    use domain::error::SourceError;
    use domain::torrent::TorrentRelease;

    use super::find_releases;
    use crate::ports::{BoxFuture, TorrentIndex, TorrentQuery};
    use crate::torrent::{Decoders, PickRules};

    struct FakeIndex {
        id: &'static str,
        answer: Result<Vec<TorrentRelease>, SourceError>,
        asked: Mutex<u32>,
    }

    impl TorrentIndex for FakeIndex {
        fn id(&self) -> &str {
            self.id
        }

        fn releases(
            &self,
            _query: TorrentQuery,
        ) -> BoxFuture<'_, Result<Vec<TorrentRelease>, SourceError>> {
            *self.asked.lock().unwrap() += 1;
            let answer = self.answer.clone();
            Box::pin(async move { answer })
        }
    }

    fn release(title: &str) -> TorrentRelease {
        TorrentRelease {
            index: "x".into(),
            title: title.into(),
            info_hash: "c9e15763f722f23e98a29decdfae341b98d53056".into(),
            size_bytes: 1 << 30,
            seeders: Some(50),
            trusted: true,
            best: false,
            dual_audio: false,
            public: true,
            files: Vec::new(),
            trackers: Vec::new(),
        }
    }

    fn index(id: &'static str, answer: Result<Vec<TorrentRelease>, SourceError>) -> Arc<FakeIndex> {
        Arc::new(FakeIndex {
            id,
            answer,
            asked: Mutex::new(0),
        })
    }

    fn query() -> TorrentQuery {
        TorrentQuery {
            catalog_id: Some(1),
            titles: vec!["Show".into()],
            episode: 3,
        }
    }

    fn rules() -> PickRules {
        PickRules {
            episode: 3,
            decoders: Decoders::COMMON,
            bytes_per_sec: None,
            cellular: false,
        }
    }

    #[tokio::test]
    async fn the_general_index_is_only_asked_when_the_best_one_has_nothing() {
        let best = index("best", Ok(vec![release("[A] Show - 03 (1080p)")]));
        let general = index("general", Ok(vec![release("[B] Show - 03 (720p)")]));
        let indexes: Vec<Arc<dyn TorrentIndex>> = vec![best.clone(), general.clone()];
        let found = find_releases(&indexes, &query(), &rules()).await.unwrap();
        assert_eq!(found[0].release.title, "[A] Show - 03 (1080p)");
        assert_eq!(*general.asked.lock().unwrap(), 0);
        let empty = index("best", Ok(vec![release("[A] Show - 04 (1080p)")]));
        let indexes: Vec<Arc<dyn TorrentIndex>> = vec![empty, general.clone()];
        let found = find_releases(&indexes, &query(), &rules()).await.unwrap();
        assert_eq!(found[0].release.title, "[B] Show - 03 (720p)");
    }

    #[tokio::test]
    async fn a_failing_index_is_reported_only_when_nothing_was_found() {
        let broken = index("best", Err(SourceError::Network("down".into())));
        let general = index("general", Ok(vec![release("[B] Show - 03 (720p)")]));
        let indexes: Vec<Arc<dyn TorrentIndex>> = vec![broken.clone(), general];
        assert_eq!(
            find_releases(&indexes, &query(), &rules())
                .await
                .unwrap()
                .len(),
            1
        );
        let only_broken: Vec<Arc<dyn TorrentIndex>> = vec![broken];
        assert!(
            find_releases(&only_broken, &query(), &rules())
                .await
                .is_err()
        );
    }
}
