use std::sync::Arc;

use domain::torrent::TorrentFile;
use librqbit::TorrentMetadata;

pub fn files_of(metadata: &Arc<TorrentMetadata>) -> Vec<TorrentFile> {
    metadata
        .file_infos
        .iter()
        .map(|file| TorrentFile {
            path: file.relative_filename.to_string_lossy().replace('\\', "/"),
            size_bytes: file.len,
        })
        .collect()
}

pub fn name_of(path: &str) -> String {
    path.rsplit('/').next().unwrap_or(path).to_string()
}

pub fn mime_of(name: &str) -> &'static str {
    if name.to_lowercase().ends_with(".mp4") {
        "video/mp4"
    } else {
        "video/x-matroska"
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_and_types_come_from_the_path() {
        assert_eq!(name_of("Show/[G] Show - 01.mkv"), "[G] Show - 01.mkv");
        assert_eq!(mime_of("a.MP4"), "video/mp4");
        assert_eq!(mime_of("a.mkv"), "video/x-matroska");
    }
}
