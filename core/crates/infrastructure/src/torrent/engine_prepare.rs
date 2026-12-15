use std::collections::HashSet;
use std::path::Path;
use std::sync::atomic::{AtomicBool, AtomicU64};
use std::sync::{Arc, Mutex};

use application::ports::{TorrentPlayback, TorrentRequest};
use domain::error::SourceError;
use librqbit::{AddTorrent, AddTorrentOptions, ManagedTorrent, Session};
use tokio::task::JoinHandle;

use super::engine_files::{files_of, mime_of, name_of};
use super::engine_steps::{PREPARE_WAIT, failed, opener, prebuffer, watch, within};
use super::local_stream::{LocalStream, Served};
use super::magnet::{choose_file, magnet};
use super::subtitle_feed::{Subtitles, follow};

pub const PEER_LIMIT: usize = 12;

pub type Current = Arc<Mutex<Option<Arc<ManagedTorrent>>>>;

pub struct Active {
    pub session: Arc<Session>,
    pub handle: Arc<ManagedTorrent>,
    pub stream: LocalStream,
    pub watcher: JoinHandle<()>,
    pub stop: Arc<AtomicBool>,
}

pub struct Preparing<'a> {
    pub session: Arc<Session>,
    pub folder: &'a Path,
    pub current: &'a Current,
    pub subtitles: Subtitles,
    pub stop: Arc<AtomicBool>,
}

pub fn add_options(folder: &Path, info_hash: &str) -> AddTorrentOptions {
    AddTorrentOptions {
        paused: true,
        overwrite: true,
        output_folder: Some(folder.join(info_hash).to_string_lossy().into_owned()),
        peer_limit: Some(PEER_LIMIT),
        ..Default::default()
    }
}

pub async fn prepare(
    parts: Preparing<'_>,
    request: TorrentRequest,
) -> Result<(TorrentPlayback, Active), SourceError> {
    let Preparing {
        session,
        folder,
        current,
        subtitles,
        stop,
    } = parts;
    let link = magnet(&request.info_hash, &request.trackers);
    let options = add_options(folder, &request.info_hash);
    let added = within(
        PREPARE_WAIT,
        session.add_torrent(AddTorrent::from_url(link), Some(options)),
    )
    .await?;
    let handle = added
        .into_handle()
        .ok_or_else(|| failed("the torrent was not added"))?;
    *current.lock().unwrap() = Some(handle.clone());
    let files = handle.with_metadata(files_of).map_err(failed)?;
    let index = choose_file(&files, request.file_path.as_deref(), request.episode)
        .ok_or_else(|| SourceError::NotFound("no video file for this episode".into()))?;
    within(PREPARE_WAIT, handle.wait_until_initialized()).await?;
    within(
        PREPARE_WAIT,
        session.update_only_files(&handle, &HashSet::from([index])),
    )
    .await?;
    within(PREPARE_WAIT, session.unpause(&handle)).await?;
    within(PREPARE_WAIT, prebuffer(&handle, index)).await?;
    let name = name_of(&files[index].path);
    let served = Served {
        open: opener(&handle, index),
        len: files[index].size_bytes,
        mime: mime_of(&name),
        read_at: Arc::new(AtomicU64::new(0)),
    };
    let read_at = served.read_at.clone();
    let stream = LocalStream::serve(served, &name).await.map_err(failed)?;
    let tracks = if name.to_lowercase().ends_with(".mkv") {
        follow(&handle, index, read_at.clone(), stop.clone(), subtitles).await
    } else {
        Vec::new()
    };
    let playback = TorrentPlayback {
        url: stream.url(),
        file_name: name,
        size_bytes: files[index].size_bytes,
        tracks,
    };
    let watcher = watch(session.clone(), handle.clone(), read_at);
    let active = Active {
        session,
        handle,
        stream,
        watcher,
        stop,
    };
    Ok((playback, active))
}

#[cfg(test)]
mod tests {
    use std::path::Path;

    use super::{PEER_LIMIT, add_options};

    #[test]
    fn a_torrent_starts_paused_in_its_own_folder_with_few_peers() {
        let options = add_options(Path::new("cache"), "abc");
        assert!(options.paused);
        assert_eq!(options.peer_limit, Some(PEER_LIMIT));
        let folder = options.output_folder.unwrap();
        assert!(folder.starts_with("cache") && folder.ends_with("abc"));
    }
}
