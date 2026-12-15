use domain::torrent::{TorrentFile, TorrentRelease};
use serde_json::Value;

const GIB: f64 = 1_073_741_824.0;
const MIB: f64 = 1_048_576.0;

pub fn seeders_in(text: &str) -> Option<u32> {
    let after = text.split('\u{1F464}').nth(1)?;
    after.split_whitespace().next()?.parse().ok()
}

pub fn size_in(text: &str) -> Option<u64> {
    let after = text.split('\u{1F4BE}').nth(1)?;
    let mut words = after.split_whitespace();
    let amount: f64 = words.next()?.replace(',', "").parse().ok()?;
    let unit = match words.next()? {
        "GB" => GIB,
        "MB" => MIB,
        _ => return None,
    };
    Some((amount * unit) as u64)
}

fn release_of(index: &str, stream: &Value) -> Option<TorrentRelease> {
    let info_hash = stream.get("infoHash")?.as_str()?.to_lowercase();
    let title = stream.get("title")?.as_str()?;
    let name = title.lines().next()?.trim().to_string();
    let size = size_in(title).unwrap_or(0);
    let filename = stream
        .pointer("/behaviorHints/filename")
        .and_then(Value::as_str)
        .map(str::to_string);
    let trackers = stream
        .get("sources")
        .and_then(Value::as_array)
        .map(|sources| {
            sources
                .iter()
                .filter_map(Value::as_str)
                .filter_map(|source| source.strip_prefix("tracker:"))
                .map(str::to_string)
                .collect()
        })
        .unwrap_or_default();
    let lower = title.to_lowercase();
    Some(TorrentRelease {
        index: index.to_string(),
        dual_audio: lower.contains("dual audio") || lower.contains("dual-audio"),
        title: name,
        info_hash,
        size_bytes: size,
        seeders: seeders_in(title),
        trusted: false,
        best: false,
        public: true,
        files: filename
            .map(|path| {
                vec![TorrentFile {
                    path,
                    size_bytes: size,
                }]
            })
            .unwrap_or_default(),
        trackers,
    })
}

pub fn parse_streams(index: &str, body: &str) -> Option<Vec<TorrentRelease>> {
    let root: Value = serde_json::from_str(body).ok()?;
    let streams = root.get("streams")?.as_array()?;
    Some(
        streams
            .iter()
            .filter_map(|stream| release_of(index, stream))
            .filter(TorrentRelease::has_usable_hash)
            .collect(),
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    const STREAMS: &str = include_str!("../../../fixtures/torrentio/streams.json");

    #[test]
    fn each_stream_becomes_a_release_with_its_episode_file() {
        let releases = parse_streams("torrentio", STREAMS).unwrap();
        assert_eq!(releases.len(), 3);
        let dub = &releases[2];
        assert!(dub.title.contains("Rapta"));
        assert_eq!(dub.seeders, Some(322));
        assert_eq!(dub.size_bytes, (270.09 * MIB) as u64);
        assert_eq!(
            dub.files[0].path,
            "Frieren - Beyond Journey's End - S01E01.mkv"
        );
        assert!(dub.dual_audio);
        assert!(
            releases[0]
                .trackers
                .iter()
                .all(|tracker| tracker.contains("://"))
        );
        assert!(!releases[0].trackers.is_empty());
    }

    #[test]
    fn seeders_and_sizes_are_read_from_the_stream_line() {
        assert_eq!(seeders_in("x\n\u{1F464} 98 \u{1F4BE} 1.43 GB"), Some(98));
        assert_eq!(
            size_in("\u{1F464} 98 \u{1F4BE} 1.5 GB"),
            Some((1.5 * GIB) as u64)
        );
        assert_eq!(size_in("no size"), None);
        assert!(parse_streams("torrentio", "nope").is_none());
    }
}
