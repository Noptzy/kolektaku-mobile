use std::io::Cursor;

use application::streaming::Cue;

use super::text_cues::{ass_dialogue, plain_text};
use super::{read_subtitles, read_subtitles_live};
use crate::download::mkv::ebml::{element, id_bytes, text_element, uint_element};
use crate::download::mkv::{MkvWriter, TrackKind, TrackSpec, ids};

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

fn downloaded_episode() -> Vec<u8> {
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
        subtitle(2, "id", "Indonesia", true),
        subtitle(3, "en", "English", false),
    ];
    let mut writer = MkvWriter::start(Cursor::new(Vec::new()), &tracks).unwrap();
    writer.write_frame(1, 0, true, &[0xAA; 4000]).unwrap();
    writer.write_text(2, 100, 900, "Halo").unwrap();
    writer.write_text(3, 100, 900, "<i>Hello</i>").unwrap();
    writer.write_frame(1, 40, false, &[0xBB; 300]).unwrap();
    writer.write_frame(1, 2_000, true, &[0xCC; 4000]).unwrap();
    writer.write_text(2, 2_100, 1_500, "Sampai jumpa").unwrap();
    writer.finish(4_000.0).unwrap().into_inner()
}

fn cue(start_ms: u64, end_ms: u64, text: &str) -> Cue {
    Cue {
        start_ms,
        end_ms,
        text: text.into(),
    }
}

#[test]
fn a_downloaded_episode_gives_back_both_tracks_and_their_cues() {
    let tracks = read_subtitles(Cursor::new(downloaded_episode())).unwrap();
    assert_eq!(tracks.len(), 2);
    assert_eq!(tracks[0].language.as_deref(), Some("id"));
    assert_eq!(tracks[0].name.as_deref(), Some("Indonesia"));
    assert!(tracks[0].default);
    assert_eq!(
        tracks[0].cues,
        vec![cue(100, 1_000, "Halo"), cue(2_100, 3_600, "Sampai jumpa")]
    );
    assert!(!tracks[1].default);
    assert_eq!(tracks[1].cues, vec![cue(100, 1_000, "Hello")]);
}

#[test]
fn a_cut_off_file_keeps_the_cues_read_before_the_cut() {
    let mut bytes = downloaded_episode();
    let late = bytes
        .windows(12)
        .position(|window| window == b"Sampai jumpa")
        .unwrap();
    bytes.truncate(late - 20);
    let tracks = read_subtitles(Cursor::new(bytes)).unwrap();
    assert_eq!(tracks[0].cues, vec![cue(100, 1_000, "Halo")]);
}

#[test]
fn a_file_that_is_not_matroska_is_refused() {
    assert!(read_subtitles(Cursor::new(b"RIFF....WAVEfmt ".to_vec())).is_err());
}

fn simple(track: u8, relative: i16, text: &str) -> Vec<u8> {
    let mut block = vec![0x80 | track];
    block.extend(relative.to_be_bytes());
    block.push(0x80);
    block.extend(text.as_bytes());
    element(ids::SIMPLE_BLOCK, &block)
}

fn grouped(track: u8, relative: i16, ticks: u64, text: &str) -> Vec<u8> {
    let mut block = vec![0x80 | track];
    block.extend(relative.to_be_bytes());
    block.push(0);
    block.extend(text.as_bytes());
    let mut group = element(ids::BLOCK, &block);
    group.extend(uint_element(ids::BLOCK_DURATION, ticks));
    element(ids::BLOCK_GROUP, &group)
}

fn ass_release() -> Vec<u8> {
    let mut bytes = element(ids::EBML, &text_element(ids::DOC_TYPE, "matroska"));
    bytes.extend(id_bytes(ids::SEGMENT));
    bytes.push(0xFF);
    bytes.extend(element(
        ids::INFO,
        &uint_element(ids::TIMESTAMP_SCALE, 100_000),
    ));
    let entry = [
        uint_element(ids::TRACK_NUMBER, 3),
        uint_element(ids::TRACK_TYPE, 17),
        text_element(ids::CODEC_ID, "S_TEXT/ASS"),
        text_element(ids::LANGUAGE, "eng"),
        uint_element(ids::FLAG_DEFAULT, 0),
    ]
    .concat();
    bytes.extend(element(ids::TRACKS, &element(ids::TRACK_ENTRY, &entry)));
    bytes.extend(id_bytes(ids::CLUSTER));
    bytes.push(0xFF);
    bytes.extend(uint_element(ids::TIMESTAMP, 10_000));
    bytes.extend(simple(3, 5_000, "0,0,Default,,0,0,0,,{\\i1}Halo\\Ndunia"));
    bytes.extend(simple(3, 6_000, "1,0,Sign,,0,0,0,,{\\pos(10,10)}PAPAN"));
    bytes.extend(simple(1, 6_000, "video bytes"));
    bytes.extend(element(ids::CUES, &[]));
    let mut later = uint_element(ids::TIMESTAMP, 20_000);
    later.extend(grouped(3, 0, 10_000, "2,0,Default,,0,0,0,,Lagi"));
    bytes.extend(element(ids::CLUSTER, &later));
    bytes
}

#[test]
fn a_release_with_ass_subtitles_and_open_ended_clusters_is_read() {
    let tracks = read_subtitles(Cursor::new(ass_release())).unwrap();
    assert_eq!(tracks.len(), 1);
    assert_eq!(tracks[0].language.as_deref(), Some("eng"));
    assert!(!tracks[0].default);
    assert_eq!(
        tracks[0].cues,
        vec![cue(1_500, 4_500, "Halo\ndunia"), cue(2_000, 3_000, "Lagi")]
    );
}

#[test]
fn only_plain_dialogue_is_kept_from_ass_lines() {
    assert_eq!(
        ass_dialogue("0,0,Default,,0,0,0,,Satu, dua").as_deref(),
        Some("Satu, dua")
    );
    assert_eq!(ass_dialogue("0,0,Default,,0,0,0,Scroll up,Teks"), None);
    assert_eq!(ass_dialogue("0,0,Song,,0,0,0,,{\\k20}la{\\k30}la"), None);
    assert_eq!(ass_dialogue("0,0,Sign,,0,0,0,,{\\clip(0,0,5,5)}X"), None);
    assert_eq!(ass_dialogue("0,0,Default,,0,0,0,,{\\an8}"), None);
    assert_eq!(ass_dialogue("terlalu,pendek"), None);
}

#[test]
fn plain_text_loses_its_tags() {
    assert_eq!(
        plain_text("<i>Miring</i>\n<b>Tebal</b>").as_deref(),
        Some("Miring\nTebal")
    );
    assert_eq!(plain_text("<i></i>"), None);
}

#[test]
fn tracks_and_cues_are_reported_while_the_file_is_still_being_read() {
    let mut updates: Vec<Vec<usize>> = Vec::new();
    let mut note = |tracks: Vec<super::SubtitleTrack>| {
        updates.push(tracks.iter().map(|track| track.cues.len()).collect());
    };
    let tracks = read_subtitles_live(Cursor::new(downloaded_episode()), 1, &mut note, &mut |_| {
        None
    })
    .unwrap();
    assert_eq!(updates.first(), Some(&vec![0, 0]));
    assert!(updates.len() >= 2);
    assert_eq!(tracks[0].cues.len(), 2);
}
