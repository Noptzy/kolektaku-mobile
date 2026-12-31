use super::placing::{Placing, placing};
use super::shifts::beats;
use crate::streaming::Cue;

const SAME_MS: u64 = 400;
const LEAST_MATCH: f64 = 0.4;
const SURE_MATCH: f64 = 0.5;
const SAME_TIMELINE: f64 = 0.6;
const PAL: f64 = 25.0 / 23.976;
const SCALES: [f64; 3] = [1.0, PAL, 1.0 / PAL];

fn is_told(guide: &[Cue], at: u64) -> bool {
    let next = guide.partition_point(|cue| cue.start_ms + SAME_MS < at);
    guide
        .get(next)
        .is_some_and(|cue| cue.start_ms <= at + SAME_MS)
}

pub fn same_timeline(one: &[Cue], other: &[Cue]) -> bool {
    let (less, more) = if one.len() <= other.len() {
        (one, other)
    } else {
        (other, one)
    };
    let hits = less.iter().filter(|cue| is_told(more, cue.start_ms));
    hits.count() as f64 >= less.len() as f64 * SAME_TIMELINE
}

fn tidy(mut lines: Vec<Cue>) -> Vec<Cue> {
    lines.sort_by_key(|cue| cue.start_ms);
    for at in 1..lines.len() {
        let next = lines[at].start_ms;
        let before = &mut lines[at - 1];
        before.end_ms = before.end_ms.min(next.max(before.start_ms + 1));
    }
    lines
}

fn moved(cue: &Cue, scale: f64, shift: f64) -> Option<Cue> {
    let from = cue.start_ms as f64 * scale + shift;
    let length = (cue.end_ms.saturating_sub(cue.start_ms)) as f64 * scale;
    (from >= 0.0).then(|| Cue {
        start_ms: from.round() as u64,
        end_ms: (from + length).round() as u64,
        text: cue.text.clone(),
    })
}

pub fn retimed(lines: &[Cue], guide: &[Cue]) -> Option<Vec<Cue>> {
    let told = beats(guide, 1.0);
    let mut best: Option<(f64, Placing)> = None;
    for scale in SCALES {
        let Some(found) = placing(&beats(lines, scale), &told) else {
            continue;
        };
        let sure = found.share >= SURE_MATCH;
        let better = best.as_ref().is_none_or(|(_, one)| found.share > one.share);
        if better && found.share >= LEAST_MATCH {
            best = Some((scale, found));
        }
        if sure {
            break;
        }
    }
    let (scale, placed) = best?;
    let all = lines
        .iter()
        .zip(placed.shifts)
        .filter_map(|(cue, shift)| moved(cue, scale, shift?))
        .collect();
    Some(tidy(all))
}

#[cfg(test)]
#[path = "retime_tests.rs"]
mod tests;
