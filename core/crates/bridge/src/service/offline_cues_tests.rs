use std::io::Cursor;
use std::path::PathBuf;

use application::testing::FakeCatalog;
use infrastructure::download::mkv::{MkvWriter, TrackKind, TrackSpec};

use super::offline::{file_at, stored_subtitles, subtitles_from_file};
use super::service_support::{Folder, state_with_catalog};

fn subtitle(number: u64, language: &str, name: &str, default: bool) -> TrackSpec {
    TrackSpec {
        number,
        kind: TrackKind::Subtitle,
        codec_id: "S_TEXT/UTF8",
        codec_private: None,
        language: Some(language.into()),
        name: Some(name.into()),
        default,
    }
}

fn old_download(folder: &Folder) -> PathBuf {
    let video = TrackSpec {
        number: 1,
        kind: TrackKind::Video {
            width: 640,
            height: 360,
        },
        codec_id: "V_MPEG4/ISO/AVC",
        codec_private: Some(vec![1, 0x64, 0, 0x1F, 0xFF, 0xE1, 0, 0, 1, 0, 0]),
        language: None,
        name: None,
        default: true,
    };
    let tracks = [
        video,
        subtitle(2, "id", "Indonesia (terjemahan otomatis)", true),
    ];
    let mut writer = MkvWriter::start(Cursor::new(Vec::new()), &tracks).unwrap();
    writer.write_frame(1, 0, true, &[0xAA; 2000]).unwrap();
    writer.write_text(2, 500, 1_000, "Halo").unwrap();
    let bytes = writer.finish(2_000.0).unwrap().into_inner();
    let path = folder.0.join("Judul - Episode 01.mkv");
    std::fs::write(&path, bytes).unwrap();
    path
}

#[tokio::test]
async fn an_old_download_is_read_once_and_then_served_from_the_database() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    assert_eq!(stored_subtitles(&state, 4).await.unwrap(), None);
    let path = old_download(&folder);
    let read = subtitles_from_file(&state, 4, file_at(path.to_str().unwrap()).unwrap())
        .await
        .unwrap();
    assert_eq!(read[0].name, "Indonesia (terjemahan otomatis)");
    assert!(read[0].is_default);
    assert_eq!(read[0].cues[0].text, "Halo");
    std::fs::remove_file(&path).unwrap();
    assert_eq!(stored_subtitles(&state, 4).await.unwrap(), Some(read));
}

#[tokio::test]
async fn a_missing_or_foreign_file_is_reported_and_nothing_is_stored() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    let missing = folder.0.join("hilang.mkv");
    assert!(file_at(missing.to_str().unwrap()).is_err());
    let other = folder.0.join("lain.mp4");
    std::fs::write(&other, b"not matroska at all").unwrap();
    let outcome = subtitles_from_file(&state, 5, file_at(other.to_str().unwrap()).unwrap()).await;
    assert!(outcome.is_err());
    assert_eq!(stored_subtitles(&state, 5).await.unwrap(), None);
}
