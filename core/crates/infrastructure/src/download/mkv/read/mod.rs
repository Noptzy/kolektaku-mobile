mod blocks;
mod elements;
mod text_cues;
mod tracks;

use std::collections::HashSet;
use std::io::{self, Read, Seek};

use application::streaming::Cue;

use super::ids;
use blocks::{ClusterScan, TextBlock};
use elements::{Header, Walker, invalid, is_end_of_file};
pub use text_cues::{ass_dialogue, plain_text};
use tracks::{TrackInfo, read_tracks};

const DEFAULT_SCALE_NS: u64 = 1_000_000;
const TAGS: u32 = 0x1254_C367;
const ATTACHMENTS: u32 = 0x1941_A469;
const CHAPTERS: u32 = 0x1043_A770;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SubtitleTrack {
    pub number: u64,
    pub language: Option<String>,
    pub name: Option<String>,
    pub default: bool,
    pub cues: Vec<Cue>,
}

fn is_top_level(id: u32) -> bool {
    [
        ids::CLUSTER,
        ids::CUES,
        ids::INFO,
        ids::TRACKS,
        ids::SEEK_HEAD,
        TAGS,
        ATTACHMENTS,
        CHAPTERS,
    ]
    .contains(&id)
}

fn read_scale<R: Read + Seek>(walker: &mut Walker<R>, info: &Header) -> io::Result<u64> {
    let mut scale = DEFAULT_SCALE_NS;
    let end = info.end().ok_or_else(|| invalid("unsized info"))?;
    while walker.position() < end {
        let field = walker.header()?;
        if field.id == ids::TIMESTAMP_SCALE {
            scale = walker.uint(&field)?.max(1);
        } else {
            walker.skip(&field)?;
        }
    }
    Ok(scale)
}

struct Found {
    scale_ns: u64,
    tracks: Vec<TrackInfo>,
    blocks: Vec<TextBlock>,
}

fn walk<R: Read + Seek>(walker: &mut Walker<R>, found: &mut Found) -> io::Result<()> {
    let ebml = walker.header()?;
    if ebml.id != ids::EBML {
        return Err(invalid("not a Matroska file"));
    }
    walker.skip(&ebml)?;
    let segment = walker.header()?;
    if segment.id != ids::SEGMENT {
        return Err(invalid("no segment"));
    }
    let mut wanted = HashSet::new();
    let mut pending = None;
    loop {
        if segment.end().is_some_and(|end| walker.position() >= end) {
            return Ok(());
        }
        let header = match pending.take() {
            Some(header) => header,
            None => walker.header()?,
        };
        match header.id {
            ids::INFO => found.scale_ns = read_scale(walker, &header)?,
            ids::TRACKS => {
                found.tracks = read_tracks(walker, &header)?;
                wanted = found
                    .tracks
                    .iter()
                    .filter(|track| track.is_text())
                    .map(|track| track.number)
                    .collect();
            }
            ids::CLUSTER => {
                let scan = ClusterScan {
                    wanted: &wanted,
                    scale_ns: found.scale_ns,
                };
                pending = scan.scan(walker, &header, &mut found.blocks)?;
            }
            _ if header.end().is_some() => walker.skip(&header)?,
            _ => return Ok(()),
        }
    }
}

pub fn read_subtitles<R: Read + Seek>(reader: R) -> io::Result<Vec<SubtitleTrack>> {
    let mut walker = Walker::new(reader)?;
    let mut found = Found {
        scale_ns: DEFAULT_SCALE_NS,
        tracks: Vec::new(),
        blocks: Vec::new(),
    };
    match walk(&mut walker, &mut found) {
        Err(error) if !is_end_of_file(&error) => return Err(error),
        _ if found.tracks.is_empty() => return Err(invalid("no tracks")),
        _ => {}
    }
    Ok(found
        .tracks
        .iter()
        .filter(|track| track.is_text())
        .map(|track| SubtitleTrack {
            number: track.number,
            language: track.language.clone(),
            name: track.name.clone(),
            default: track.default,
            cues: text_cues::cues_for(track, &found.blocks),
        })
        .collect())
}

#[cfg(test)]
mod tests;
