use std::collections::HashSet;
use std::io::{self, Read, Seek};

use super::elements::{Header, Walker, invalid, is_end_of_file, varint_of};
use crate::download::mkv::ids;

const LARGEST_TEXT_BLOCK: u64 = 256 * 1024;
const PEEK: u64 = 8;
const LACING: u8 = 0x06;
const NANOS_PER_MS: u64 = 1_000_000;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TextBlock {
    pub track: u64,
    pub start_ms: u64,
    pub duration_ms: Option<u64>,
    pub data: Vec<u8>,
}

pub struct ClusterScan<'a> {
    pub wanted: &'a HashSet<u64>,
    pub scale_ns: u64,
}

struct RawBlock {
    track: u64,
    relative: i16,
    data: Vec<u8>,
}

fn raw_block<R: Read + Seek>(
    walker: &mut Walker<R>,
    block: &Header,
    wanted: &HashSet<u64>,
) -> io::Result<Option<RawBlock>> {
    let end = block.end().ok_or_else(|| invalid("unsized block"))?;
    let mut peek = vec![0u8; block.size.min(PEEK) as usize];
    walker.read_exact(&mut peek)?;
    let parsed = varint_of(&peek).filter(|(track, _)| wanted.contains(track));
    let (Some((track, length)), true) = (parsed, block.size <= LARGEST_TEXT_BLOCK) else {
        walker.seek_to(end)?;
        return Ok(None);
    };
    let mut whole = peek;
    let mut rest = vec![0u8; (block.size as usize).saturating_sub(whole.len())];
    walker.read_exact(&mut rest)?;
    whole.extend(rest);
    let Some(head) = whole.get(length..length + 3) else {
        return Ok(None);
    };
    if head[2] & LACING != 0 {
        return Ok(None);
    }
    Ok(Some(RawBlock {
        track,
        relative: i16::from_be_bytes([head[0], head[1]]),
        data: whole[length + 3..].to_vec(),
    }))
}

impl ClusterScan<'_> {
    fn millis(&self, ticks: i64) -> u64 {
        let nanos = i128::from(ticks.max(0)) * i128::from(self.scale_ns);
        u64::try_from(nanos / i128::from(NANOS_PER_MS)).unwrap_or(u64::MAX)
    }

    fn block_of(&self, raw: RawBlock, cluster_time: u64, ticks: Option<u64>) -> TextBlock {
        let start = i64::try_from(cluster_time).unwrap_or(i64::MAX) + i64::from(raw.relative);
        TextBlock {
            track: raw.track,
            start_ms: self.millis(start),
            duration_ms: ticks.map(|ticks| self.millis(i64::try_from(ticks).unwrap_or(i64::MAX))),
            data: raw.data,
        }
    }

    fn group<R: Read + Seek>(
        &self,
        walker: &mut Walker<R>,
        group: &Header,
        cluster_time: u64,
    ) -> io::Result<Option<TextBlock>> {
        let end = group.end().ok_or_else(|| invalid("unsized block group"))?;
        let (mut raw, mut ticks) = (None, None);
        while walker.position() < end {
            let child = walker.header()?;
            match child.id {
                ids::BLOCK => raw = raw_block(walker, &child, self.wanted)?,
                ids::BLOCK_DURATION => ticks = Some(walker.uint(&child)?),
                _ => walker.skip(&child)?,
            }
            if raw.is_none() && child.id == ids::BLOCK {
                walker.seek_to(end)?;
            }
        }
        Ok(raw.map(|raw| self.block_of(raw, cluster_time, ticks)))
    }

    pub fn scan<R: Read + Seek>(
        &self,
        walker: &mut Walker<R>,
        cluster: &Header,
        found: &mut Vec<TextBlock>,
    ) -> io::Result<Option<Header>> {
        let mut cluster_time = 0;
        loop {
            if cluster.end().is_some_and(|end| walker.position() >= end) {
                return Ok(None);
            }
            let child = match walker.header() {
                Ok(child) => child,
                Err(error) if is_end_of_file(&error) => return Ok(None),
                Err(error) => return Err(error),
            };
            if cluster.end().is_none() && super::is_top_level(child.id) {
                return Ok(Some(child));
            }
            match child.id {
                ids::TIMESTAMP => cluster_time = walker.uint(&child)?,
                ids::SIMPLE_BLOCK => {
                    if let Some(raw) = raw_block(walker, &child, self.wanted)? {
                        found.push(self.block_of(raw, cluster_time, None));
                    }
                }
                ids::BLOCK_GROUP => found.extend(self.group(walker, &child, cluster_time)?),
                _ => walker.skip(&child)?,
            }
        }
    }
}
