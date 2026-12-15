use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use application::ports::{TorrentSubtitle, TorrentTrack};
use librqbit::ManagedTorrent;

use super::blocking_stream::BlockingStream;
use super::read_ahead::READ_AHEAD_BYTES;
use crate::download::mkv::{SubtitleTrack, read_subtitles_live};

const CLUSTERS_PER_UPDATE: usize = 20;
const TRACKS_WAIT: Duration = Duration::from_secs(5);
const POLL: Duration = Duration::from_millis(100);
const NOT_DIALOGUE: [&str; 3] = ["sign", "song", "forced"];
const JUMP_GAP: u64 = 16 * 1024 * 1024;
const JUMP_BACK: u64 = 8 * 1024 * 1024;
const INDEX_TAIL: u64 = 8 * 1024 * 1024;

pub type Subtitles = Arc<Mutex<Vec<TorrentSubtitle>>>;

pub fn subtitle_of(track: SubtitleTrack) -> TorrentSubtitle {
    let name = track
        .name
        .clone()
        .filter(|name| !name.trim().is_empty())
        .unwrap_or_else(|| format!("Subtitle {}", track.number));
    let lower = name.to_lowercase();
    TorrentSubtitle {
        track: TorrentTrack {
            dialogue: !NOT_DIALOGUE.iter().any(|word| lower.contains(word)),
            name,
            language: track.language.filter(|code| code != "und"),
        },
        cues: track.cues,
    }
}

pub fn jump_target(reader_at: u64, player_at: u64, file_len: u64) -> Option<u64> {
    let far = player_at > reader_at + JUMP_GAP;
    let reading_index = player_at + INDEX_TAIL >= file_len;
    (far && !reading_index).then(|| player_at.saturating_sub(JUMP_BACK).max(reader_at))
}

pub async fn follow(
    handle: &Arc<ManagedTorrent>,
    index: usize,
    player_at: Arc<AtomicU64>,
    stop: Arc<AtomicBool>,
    store: Subtitles,
) -> Vec<TorrentTrack> {
    store.lock().unwrap().clear();
    let Ok(stream) = handle.clone().stream(index).await else {
        return Vec::new();
    };
    let known = Arc::new(AtomicBool::new(false));
    let (seen, kept) = (known.clone(), store.clone());
    let runtime = tokio::runtime::Handle::current();
    let file_len = stream.len();
    let player = player_at.clone();
    tokio::task::spawn_blocking(move || {
        let lead = READ_AHEAD_BYTES / 2;
        let reader = BlockingStream::new(runtime, stream, player_at, lead, stop);
        let mut note = |tracks: Vec<SubtitleTrack>| {
            *kept.lock().unwrap() = tracks.into_iter().map(subtitle_of).collect();
            seen.store(true, Ordering::SeqCst);
        };
        let mut jump = |at: u64| jump_target(at, player.load(Ordering::SeqCst), file_len);
        let _ = read_subtitles_live(reader, CLUSTERS_PER_UPDATE, &mut note, &mut jump);
    });
    let waited = tokio::time::timeout(TRACKS_WAIT, async {
        while !known.load(Ordering::SeqCst) {
            tokio::time::sleep(POLL).await;
        }
    })
    .await;
    if waited.is_err() {
        return Vec::new();
    }
    let tracks = store.lock().unwrap();
    tracks
        .iter()
        .map(|subtitle| subtitle.track.clone())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::subtitle_of;
    use crate::download::mkv::SubtitleTrack;

    fn track(name: Option<&str>, language: Option<&str>) -> SubtitleTrack {
        SubtitleTrack {
            number: 3,
            language: language.map(str::to_string),
            name: name.map(str::to_string),
            default: false,
            cues: Vec::new(),
        }
    }

    #[test]
    fn signs_and_songs_tracks_are_not_dialogue() {
        assert!(
            subtitle_of(track(Some("Full Subtitles"), Some("eng")))
                .track
                .dialogue
        );
        assert!(
            !subtitle_of(track(Some("Signs & Songs"), Some("eng")))
                .track
                .dialogue
        );
        assert!(
            !subtitle_of(track(Some("English (Forced)"), None))
                .track
                .dialogue
        );
    }

    #[test]
    fn unnamed_and_undetermined_tracks_get_plain_values() {
        let plain = subtitle_of(track(None, Some("und")));
        assert_eq!(plain.track.name, "Subtitle 3");
        assert_eq!(plain.track.language, None);
    }

    #[test]
    fn the_reader_follows_a_far_seek_but_not_the_index_read() {
        const MB: u64 = 1024 * 1024;
        let len = 1500 * MB;
        assert_eq!(super::jump_target(10 * MB, 20 * MB, len), None);
        assert_eq!(super::jump_target(10 * MB, 600 * MB, len), Some(592 * MB));
        assert_eq!(super::jump_target(10 * MB, len - MB, len), None);
        assert_eq!(super::jump_target(590 * MB, 400 * MB, len), None);
    }
}
