use std::io::Cursor;

use super::read_subtitles_live;
use crate::download::mkv::{MkvWriter, TrackKind, TrackSpec, ids};

fn track(number: u64, kind: TrackKind, codec_id: &'static str) -> TrackSpec {
    TrackSpec {
        number,
        kind,
        codec_id,
        codec_private: None,
        language: Some("en".into()),
        name: None,
        default: true,
    }
}

fn five_clusters() -> Vec<u8> {
    let tracks = [
        track(
            1,
            TrackKind::Video {
                width: 640,
                height: 360,
            },
            "V_MPEG4/ISO/AVC",
        ),
        track(2, TrackKind::Subtitle, "S_TEXT/UTF8"),
    ];
    let mut writer = MkvWriter::start(Cursor::new(Vec::new()), &tracks).unwrap();
    for step in 0..5i64 {
        let at = step * 4_000;
        writer.write_frame(1, at, true, &[0x1F; 3000]).unwrap();
        writer
            .write_text(2, at + 100, 900, &format!("Line {step}"))
            .unwrap();
    }
    writer.finish(20_000.0).unwrap().into_inner()
}

fn cluster_starts(bytes: &[u8]) -> Vec<u64> {
    let wanted = ids::CLUSTER.to_be_bytes();
    bytes
        .windows(4)
        .enumerate()
        .filter(|(_, window)| *window == wanted)
        .map(|(at, _)| at as u64)
        .collect()
}

#[test]
fn a_far_jump_resumes_at_the_next_cluster_and_skips_the_gap() {
    let bytes = five_clusters();
    let starts = cluster_starts(&bytes);
    assert_eq!(starts.len(), 5);
    let target = starts[1] + 10;
    let mut asked = false;
    let mut jump = |_position: u64| {
        let first = !asked;
        asked = true;
        first.then_some(target)
    };
    let tracks = read_subtitles_live(Cursor::new(bytes), 1, &mut |_| {}, &mut jump).unwrap();
    let texts: Vec<&str> = tracks[0].cues.iter().map(|cue| cue.text.as_str()).collect();
    assert_eq!(texts, ["Line 2", "Line 3", "Line 4"]);
}

#[test]
fn without_a_jump_every_cluster_is_read() {
    let tracks =
        read_subtitles_live(Cursor::new(five_clusters()), 1, &mut |_| {}, &mut |_| None).unwrap();
    assert_eq!(tracks[0].cues.len(), 5);
}
