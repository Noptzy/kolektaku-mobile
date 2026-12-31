use crate::streaming::Cue;

const WINDOW: usize = 12;
const STEP: usize = 6;
const SLOT_MS: f64 = 250.0;
const REACH_MS: f64 = 2_400_000.0;
const NEAR_MS: f64 = 400.0;
const LEAST_POINTS: usize = 12;
const APART_MS: f64 = 500.0;
const MOST: usize = 48;

#[derive(Clone, Copy)]
pub struct Beat {
    pub start: f64,
    pub length: f64,
}

pub fn beats(lines: &[Cue], scale: f64) -> Vec<Beat> {
    lines
        .iter()
        .map(|cue| Beat {
            start: cue.start_ms as f64 * scale,
            length: cue.end_ms.saturating_sub(cue.start_ms) as f64 * scale,
        })
        .collect()
}

fn reachable(guide: &[Beat], from: f64, to: f64) -> impl Iterator<Item = &Beat> {
    let first = guide.partition_point(|beat| beat.start < from);
    guide[first..]
        .iter()
        .take_while(move |beat| beat.start <= to)
}

fn alike(one: &Beat, other: &Beat) -> usize {
    usize::from((one.length - other.length).abs() <= NEAR_MS)
}

pub fn points(guide: &[Beat], line: &Beat, shift: f64) -> usize {
    let at = line.start + shift;
    reachable(guide, at - NEAR_MS, at + NEAR_MS)
        .map(|beat| 1 + alike(beat, line))
        .max()
        .unwrap_or_default()
}

fn slot_of(shift: f64) -> usize {
    ((shift + REACH_MS) / SLOT_MS).round() as usize + 1
}

fn shift_of(window: &[Beat], guide: &[Beat]) -> Option<(usize, f64)> {
    let pairs = || {
        window.iter().flat_map(|line| {
            reachable(guide, line.start - REACH_MS, line.start + REACH_MS)
                .map(|beat| (beat.start - line.start, 1 + alike(beat, line)))
        })
    };
    let count = slot_of(REACH_MS) + 1;
    let mut slots = vec![0_usize; count + 1];
    for (shift, worth) in pairs() {
        slots[slot_of(shift)] += worth;
    }
    let around = |slot: usize| slots[slot - 1] + slots[slot] + slots[slot + 1];
    let best = (1..count).max_by_key(|slot| (around(*slot), slots[*slot]))?;
    if around(best) < LEAST_POINTS {
        return None;
    }
    let mut close: Vec<f64> = pairs()
        .map(|(shift, _)| shift)
        .filter(|shift| slot_of(*shift).abs_diff(best) <= 1)
        .collect();
    close.sort_by(f64::total_cmp);
    Some((around(best), close[close.len() / 2]))
}

pub fn common_shifts(own: &[Beat], guide: &[Beat]) -> Vec<f64> {
    let Some(last) = own.len().checked_sub(WINDOW) else {
        return Vec::new();
    };
    let mut found: Vec<(usize, f64)> = (0..=last)
        .step_by(STEP)
        .filter_map(|from| shift_of(&own[from..from + WINDOW], guide))
        .collect();
    found.sort_by_key(|(worth, _)| std::cmp::Reverse(*worth));
    let mut kept: Vec<f64> = Vec::new();
    for (_, shift) in found {
        if kept.iter().all(|one| (one - shift).abs() > APART_MS) {
            kept.push(shift);
        }
    }
    kept.truncate(MOST);
    kept
}
