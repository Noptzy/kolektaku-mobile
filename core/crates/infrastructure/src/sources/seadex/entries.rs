use domain::torrent::{TorrentFile, TorrentRelease};
use serde::Deserialize;

use super::SEADEX_ID;

const PUBLIC_TRACKERS: [&str; 3] = ["Nyaa", "AnimeTosho", "RuTracker"];

#[derive(Deserialize)]
struct Records {
    #[serde(default)]
    items: Vec<Entry>,
}

#[derive(Deserialize)]
struct Entry {
    #[serde(default)]
    expand: Option<Expand>,
}

#[derive(Deserialize)]
struct Expand {
    #[serde(default)]
    trs: Vec<Torrent>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Torrent {
    #[serde(default)]
    info_hash: String,
    #[serde(default)]
    release_group: String,
    #[serde(default)]
    is_best: bool,
    #[serde(default)]
    dual_audio: bool,
    #[serde(default)]
    tracker: String,
    #[serde(default)]
    files: Vec<File>,
}

#[derive(Deserialize)]
struct File {
    name: String,
    length: u64,
}

fn release_of(torrent: Torrent) -> TorrentRelease {
    let files: Vec<TorrentFile> = torrent
        .files
        .into_iter()
        .map(|file| TorrentFile {
            path: file.name,
            size_bytes: file.length,
        })
        .collect();
    let title = files
        .first()
        .map(|file| file.path.clone())
        .unwrap_or_else(|| torrent.release_group.clone());
    TorrentRelease {
        index: SEADEX_ID.to_string(),
        title,
        info_hash: torrent.info_hash.to_lowercase(),
        size_bytes: files.iter().map(|file| file.size_bytes).sum(),
        seeders: None,
        trusted: true,
        best: torrent.is_best,
        dual_audio: torrent.dual_audio,
        public: PUBLIC_TRACKERS.contains(&torrent.tracker.as_str()),
        files,
        trackers: Vec::new(),
    }
}

pub fn parse_entries(json: &str) -> Option<Vec<TorrentRelease>> {
    let records: Records = serde_json::from_str(json).ok()?;
    Some(
        records
            .items
            .into_iter()
            .filter_map(|entry| entry.expand)
            .flat_map(|expand| expand.trs)
            .map(release_of)
            .collect(),
    )
}

#[cfg(test)]
mod tests {
    use super::parse_entries;

    const ENTRY: &str = include_str!("../../../fixtures/seadex/entry.json");

    #[test]
    fn releases_carry_hash_group_best_mark_dual_audio_and_files() {
        let releases = parse_entries(ENTRY).unwrap();
        assert_eq!(releases.len(), 4);
        let best = &releases[0];
        assert!(best.best && best.dual_audio && best.public);
        assert_eq!(best.info_hash, "143ed15e5e3df072ae91adaeb149973a887590dd");
        assert_eq!(best.files.len(), 3);
        assert!(best.title.contains("S01E01"));
        assert_eq!(best.seeders, None);
    }

    #[test]
    fn entries_from_private_trackers_are_marked_private() {
        let releases = parse_entries(ENTRY).unwrap();
        let private: Vec<bool> = releases.iter().map(|release| release.public).collect();
        assert_eq!(private, vec![true, false, false, true]);
        assert!(!releases[1].has_usable_hash());
    }

    #[test]
    fn an_unknown_title_or_a_changed_answer_gives_nothing() {
        assert_eq!(parse_entries(r#"{"items":[]}"#).unwrap(), vec![]);
        assert!(parse_entries("<html>").is_none());
    }
}
