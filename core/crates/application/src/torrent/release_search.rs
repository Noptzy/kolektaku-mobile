use std::sync::Arc;

use domain::error::SourceError;
use tokio::task::JoinSet;

use super::pick_release::{PickRules, PickedRelease, pick_releases};
use super::release_season::{same_season, wanted_season};
use crate::ports::{TorrentIndex, TorrentQuery};

pub async fn find_releases(
    indexes: &[Arc<dyn TorrentIndex>],
    query: &TorrentQuery,
    rules: &PickRules,
) -> Result<Vec<PickedRelease>, SourceError> {
    let mut tasks = JoinSet::new();
    for (position, index) in indexes.iter().cloned().enumerate() {
        let query = query.clone();
        tasks.spawn(async move { (position, index.releases(query).await) });
    }
    let mut answers = tasks.join_all().await;
    answers.sort_by_key(|(position, _)| *position);
    let mut failure = None;
    let mut releases = Vec::new();
    for (_, answer) in answers {
        match answer {
            Ok(found) => releases.extend(found),
            Err(error) => {
                failure.get_or_insert(error);
            }
        }
    }
    let season = wanted_season(&query.titles);
    releases.retain(|release| same_season(&release.title, season));
    let picked = pick_releases(releases, rules);
    match failure {
        Some(error) if picked.is_empty() => Err(error),
        _ => Ok(picked),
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
    async fn every_index_is_asked_and_the_best_releases_come_first() {
        let mut remux = release("[A] Show - 03 (BD Remux 1080p)");
        remux.best = true;
        remux.seeders = None;
        let best = index("best", Ok(vec![remux]));
        let mut small = release("[B] Show - 03 (1080p)");
        small.info_hash = "d9e15763f722f23e98a29decdfae341b98d53056".into();
        let general = index("general", Ok(vec![small, release("[A] Show - 03 (1080p)")]));
        let indexes: Vec<Arc<dyn TorrentIndex>> = vec![best.clone(), general.clone()];
        let found = find_releases(&indexes, &query(), &rules()).await.unwrap();
        let titles: Vec<&str> = found
            .iter()
            .map(|picked| picked.release.title.as_str())
            .collect();
        assert_eq!(
            titles,
            ["[A] Show - 03 (BD Remux 1080p)", "[B] Show - 03 (1080p)"]
        );
        assert_eq!(*best.asked.lock().unwrap(), 1);
        assert_eq!(*general.asked.lock().unwrap(), 1);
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
