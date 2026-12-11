use std::io::{self, Read, Seek};

use super::elements::{Header, Walker};
use crate::download::mkv::ids;

const LARGEST_TRACK_FIELD: u64 = 1 << 16;
const SUBTITLE_TRACK: u64 = 17;
const TEXT_CODECS: [&str; 3] = ["S_TEXT/UTF8", "S_TEXT/ASS", "S_TEXT/SSA"];

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TrackInfo {
    pub number: u64,
    pub kind: u64,
    pub codec: String,
    pub language: Option<String>,
    pub name: Option<String>,
    pub default: bool,
}

impl TrackInfo {
    pub fn is_text(&self) -> bool {
        self.kind == SUBTITLE_TRACK && TEXT_CODECS.contains(&self.codec.as_str())
    }
}

fn text<R: Read + Seek>(walker: &mut Walker<R>, field: &Header) -> io::Result<String> {
    let body = walker.body(field, LARGEST_TRACK_FIELD)?;
    Ok(String::from_utf8_lossy(&body)
        .trim_end_matches('\0')
        .to_string())
}

fn entry<R: Read + Seek>(walker: &mut Walker<R>, entry: &Header) -> io::Result<TrackInfo> {
    let mut track = TrackInfo {
        number: 0,
        kind: 0,
        codec: String::new(),
        language: None,
        name: None,
        default: true,
    };
    let mut bcp47 = None;
    let end = entry.end().unwrap_or(u64::MAX);
    while walker.position() < end {
        let field = walker.header()?;
        match field.id {
            ids::TRACK_NUMBER => track.number = walker.uint(&field)?,
            ids::TRACK_TYPE => track.kind = walker.uint(&field)?,
            ids::FLAG_DEFAULT => track.default = walker.uint(&field)? != 0,
            ids::CODEC_ID => track.codec = text(walker, &field)?,
            ids::LANGUAGE => track.language = Some(text(walker, &field)?),
            ids::LANGUAGE_BCP47 => bcp47 = Some(text(walker, &field)?),
            ids::NAME => track.name = Some(text(walker, &field)?),
            _ => walker.skip(&field)?,
        }
    }
    track.language = bcp47.or(track.language);
    Ok(track)
}

pub fn read_tracks<R: Read + Seek>(
    walker: &mut Walker<R>,
    tracks: &Header,
) -> io::Result<Vec<TrackInfo>> {
    let mut found = Vec::new();
    let end = tracks.end().unwrap_or(u64::MAX);
    while walker.position() < end {
        let child = walker.header()?;
        if child.id == ids::TRACK_ENTRY {
            found.push(entry(walker, &child)?);
        } else {
            walker.skip(&child)?;
        }
    }
    Ok(found)
}
