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
    tokio::task::spawn_blocking(move || {
        let lead = READ_AHEAD_BYTES / 2;
        let reader = BlockingStream::new(runtime, stream, player_at, lead, stop);
        let _ = read_subtitles_live(reader, CLUSTERS_PER_UPDATE, &mut |tracks| {
            *kept.lock().unwrap() = tracks.into_iter().map(subtitle_of).collect();
            seen.store(true, Ordering::SeqCst);
        });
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
}
