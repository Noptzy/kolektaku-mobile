use super::shifts::{Beat, common_shifts, points};

const SWITCH_COST: f64 = 4.0;
const FULL_POINTS: f64 = 2.0;

type Step = Option<(usize, usize)>;

pub struct Placing {
    pub share: f64,
    pub shifts: Vec<Option<f64>>,
}

struct Board<'a> {
    own: &'a [Beat],
    known: &'a [f64],
    scores: Vec<Vec<f64>>,
    passed: Vec<usize>,
}

impl Board<'_> {
    fn switched(&mut self, line: usize, state: usize) -> (f64, Step) {
        let at = self.own[line].start + self.known[state];
        let mut best = (0.0, None);
        for (from, shift) in self.known.iter().enumerate() {
            let passed = &mut self.passed[state * self.known.len() + from];
            while *passed < line && self.own[*passed].start + shift < at {
                *passed += 1;
            }
            let Some(last) = passed.checked_sub(1).filter(|_| from != state) else {
                continue;
            };
            let score = self.scores[last][from] - SWITCH_COST;
            if score > best.0 {
                best = (score, Some((last, from)));
            }
        }
        best
    }

    fn reached(&mut self, line: usize, state: usize) -> (f64, Step) {
        let switched = self.switched(line, state);
        let Some(last) = line.checked_sub(1) else {
            return switched;
        };
        let stayed = self.scores[last][state];
        if stayed >= switched.0 {
            (stayed, Some((last, state)))
        } else {
            switched
        }
    }
}

fn walked_back(origins: &[Vec<Step>], known: &[f64], end: usize) -> Vec<Option<f64>> {
    let mut shifts = vec![None; origins.len()];
    let mut step = origins.len().checked_sub(1).map(|last| (last, end));
    while let Some((line, state)) = step {
        shifts[line] = Some(known[state]);
        step = origins[line][state];
    }
    shifts
}

pub fn placing(own: &[Beat], guide: &[Beat]) -> Option<Placing> {
    let known = common_shifts(own, guide);
    let mut board = Board {
        own,
        known: &known,
        scores: Vec::with_capacity(own.len()),
        passed: vec![0; known.len() * known.len()],
    };
    let worth = |beat: &Beat, shift: f64| points(guide, beat, shift) as f64;
    let mut origins = Vec::with_capacity(own.len());
    for (line, beat) in own.iter().enumerate() {
        let reached = (0..known.len()).map(|state| board.reached(line, state));
        let (scores, steps): (Vec<f64>, Vec<Step>) = reached.unzip();
        let told = scores.iter().zip(&known);
        board.scores.push(
            told.map(|(score, shift)| score + worth(beat, *shift))
                .collect(),
        );
        origins.push(steps);
    }
    let last = board.scores.last()?;
    let end = (0..last.len()).max_by(|a, b| last[*a].total_cmp(&last[*b]))?;
    let shifts = walked_back(&origins, &known, end);
    let total: f64 = own
        .iter()
        .zip(&shifts)
        .filter_map(|(beat, shift)| shift.map(|shift| worth(beat, shift)))
        .sum();
    Some(Placing {
        share: total / (own.len() as f64 * FULL_POINTS),
        shifts,
    })
}
