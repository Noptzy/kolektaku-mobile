use application::torrent::{episode_file, is_video};
use domain::torrent::TorrentFile;
use url::form_urlencoded::byte_serialize;

pub const OPEN_TRACKERS: [&str; 7] = [
    "udp://tracker.opentrackr.org:1337/announce",
    "udp://open.stealth.si:80/announce",
    "udp://exodus.desync.com:6969/announce",
    "udp://tracker.torrent.eu.org:451/announce",
    "udp://explodie.org:6969/announce",
    "udp://open.demonii.com:1337/announce",
    "http://nyaa.tracker.wf:7777/announce",
];

pub fn magnet(info_hash: &str, trackers: &[String]) -> String {
    let mut link = format!("magnet:?xt=urn:btih:{}", info_hash.to_lowercase());
    let all = trackers
        .iter()
        .map(String::as_str)
        .chain(OPEN_TRACKERS)
        .collect::<Vec<_>>();
    let mut seen: Vec<&str> = Vec::new();
    for tracker in all {
        if seen.contains(&tracker) {
            continue;
        }
        seen.push(tracker);
        let encoded: String = byte_serialize(tracker.as_bytes()).collect();
        link.push_str("&tr=");
        link.push_str(&encoded);
    }
    link
}

pub fn choose_file(files: &[TorrentFile], wanted: Option<&str>, episode: u32) -> Option<usize> {
    if let Some(path) = wanted
        && let Some(index) = files
            .iter()
            .position(|file| file.path.ends_with(path) || path.ends_with(&file.path))
    {
        return Some(index);
    }
    if let Some(found) = episode_file(files, episode) {
        return files.iter().position(|file| file.path == found.path);
    }
    files
        .iter()
        .enumerate()
        .filter(|(_, file)| is_video(file))
        .max_by_key(|(_, file)| file.size_bytes)
        .map(|(index, _)| index)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn file(path: &str, size: u64) -> TorrentFile {
        TorrentFile {
            path: path.into(),
            size_bytes: size,
        }
    }

    #[test]
    fn the_magnet_carries_the_hash_and_each_tracker_once() {
        let link = magnet("ABCDEF", &["http://nyaa.tracker.wf:7777/announce".into()]);
        assert!(link.starts_with("magnet:?xt=urn:btih:abcdef&tr=http%3A%2F%2Fnyaa.tracker.wf"));
        assert_eq!(link.matches("nyaa.tracker.wf").count(), 1);
        assert_eq!(link.matches("&tr=").count(), OPEN_TRACKERS.len());
    }

    #[test]
    fn the_episode_file_is_chosen_from_a_batch() {
        let files = vec![
            file("Show/[G] Show - 01 [1080p].mkv", 900),
            file("Show/[G] Show - 02 [1080p].mkv", 950),
            file("Show/readme.txt", 1),
        ];
        assert_eq!(choose_file(&files, None, 2), Some(1));
        assert_eq!(
            choose_file(&files, Some("[G] Show - 01 [1080p].mkv"), 2),
            Some(0)
        );
        let single = vec![file("movie.mkv", 5), file("extra.mkv", 9)];
        assert_eq!(choose_file(&single, None, 1), Some(1));
        assert_eq!(choose_file(&[file("a.txt", 1)], None, 1), None);
    }
}
