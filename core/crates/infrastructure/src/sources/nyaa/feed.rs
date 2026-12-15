use domain::torrent::TorrentRelease;

use super::NYAA_ID;

pub const ENGLISH_TRANSLATED: &str = "1_2";
pub const PUBLIC_TRACKER: &str = "http://nyaa.tracker.wf:7777/announce";
const UNITS: [(&str, f64); 5] = [
    ("TiB", 1_099_511_627_776.0),
    ("GiB", 1_073_741_824.0),
    ("MiB", 1_048_576.0),
    ("KiB", 1_024.0),
    ("Bytes", 1.0),
];

fn tag<'a>(block: &'a str, name: &str) -> Option<&'a str> {
    let open = format!("<{name}>");
    let close = format!("</{name}>");
    let start = block.find(&open)? + open.len();
    let end = block[start..].find(&close)? + start;
    Some(block[start..end].trim())
}

pub fn unescape(text: &str) -> String {
    let mut plain = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(at) = rest.find('&') {
        plain.push_str(&rest[..at]);
        let tail = &rest[at..];
        let Some(end) = tail.find(';').filter(|end| *end <= 8) else {
            plain.push('&');
            rest = &tail[1..];
            continue;
        };
        let entity = &tail[1..end];
        let decoded = match entity {
            "amp" => Some('&'),
            "lt" => Some('<'),
            "gt" => Some('>'),
            "quot" => Some('"'),
            "apos" => Some('\''),
            _ => entity
                .strip_prefix('#')
                .and_then(|code| code.parse::<u32>().ok())
                .and_then(char::from_u32),
        };
        match decoded {
            Some(letter) => plain.push(letter),
            None => plain.push_str(&tail[..=end]),
        }
        rest = &tail[end + 1..];
    }
    plain.push_str(rest);
    plain
}

pub fn size_bytes(text: &str) -> u64 {
    let (number, unit) = text.trim().split_once(' ').unwrap_or((text, "Bytes"));
    let factor = UNITS
        .iter()
        .find(|(name, _)| *name == unit.trim())
        .map_or(1.0, |(_, factor)| *factor);
    (number.parse::<f64>().unwrap_or(0.0) * factor) as u64
}

fn release_of(item: &str) -> Option<TorrentRelease> {
    if tag(item, "nyaa:categoryId")? != ENGLISH_TRANSLATED {
        return None;
    }
    Some(TorrentRelease {
        index: NYAA_ID.to_string(),
        title: unescape(tag(item, "title")?),
        info_hash: tag(item, "nyaa:infoHash")?.to_lowercase(),
        size_bytes: size_bytes(tag(item, "nyaa:size").unwrap_or_default()),
        seeders: tag(item, "nyaa:seeders").and_then(|count| count.parse().ok()),
        trusted: tag(item, "nyaa:trusted") == Some("Yes"),
        best: false,
        dual_audio: false,
        public: true,
        files: Vec::new(),
        trackers: vec![PUBLIC_TRACKER.to_string()],
    })
}

pub fn parse_feed(xml: &str) -> Option<Vec<TorrentRelease>> {
    if !xml.contains("<rss") {
        return None;
    }
    Some(xml.split("<item>").skip(1).filter_map(release_of).collect())
}

#[cfg(test)]
mod tests {
    use super::*;

    const FEED: &str = include_str!("../../../fixtures/nyaa/search.xml");

    #[test]
    fn every_item_carries_hash_seeders_size_and_trust() {
        let releases = parse_feed(FEED).unwrap();
        assert_eq!(releases.len(), 6);
        let first = &releases[0];
        assert!(
            first
                .title
                .starts_with("[Erai-raws] Sousou no Frieren 2nd Season")
        );
        assert_eq!(first.info_hash, "ef3e7ad1b12bdd9fc341691d8866cd1fa8374a4b");
        assert_eq!(first.seeders, Some(46));
        assert_eq!(first.size_bytes, (6.6 * 1_073_741_824.0) as u64);
        assert!(!first.trusted && first.public && first.has_usable_hash());
        assert!(releases[2].title.contains("Journey's End"));
    }

    #[test]
    fn other_categories_are_left_out() {
        let raw = FEED.replacen("<nyaa:categoryId>1_2<", "<nyaa:categoryId>1_4<", 1);
        assert_eq!(parse_feed(&raw).unwrap().len(), 5);
    }

    #[test]
    fn a_page_that_is_not_a_feed_is_reported() {
        assert!(parse_feed("<html>blocked</html>").is_none());
        assert_eq!(parse_feed("<rss></rss>").unwrap(), vec![]);
    }

    #[test]
    fn entities_and_sizes_are_read() {
        assert_eq!(
            unescape("A &amp; B &#39;C&#39; &#34;D&#34; &bogus"),
            "A & B 'C' \"D\" &bogus"
        );
        assert_eq!(size_bytes("512.0 MiB"), 536_870_912);
        assert_eq!(size_bytes("1.5 KiB"), 1_536);
        assert_eq!(size_bytes("junk"), 0);
    }
}
