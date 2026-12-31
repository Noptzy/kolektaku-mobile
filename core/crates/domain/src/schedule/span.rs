const DAY_SECS: u64 = 86_400;
const HALF_DAY_SECS: u64 = DAY_SECS / 2;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AirSpan {
    pub from_secs: u64,
    pub to_secs: u64,
}

impl AirSpan {
    pub fn new(from_secs: u64, to_secs: u64) -> Option<Self> {
        (from_secs < to_secs).then_some(Self { from_secs, to_secs })
    }

    pub fn days(&self) -> Vec<i64> {
        let first = local_day(self.from_secs);
        let end = local_day(self.to_secs).max(first + 1);
        (first..end).collect()
    }
}

fn local_day(midnight_secs: u64) -> i64 {
    ((midnight_secs + HALF_DAY_SECS) / DAY_SECS) as i64
}

#[cfg(test)]
mod tests {
    use super::*;

    const MIDNIGHT: u64 = 20_000 * DAY_SECS;
    const HOUR: u64 = 3_600;

    #[test]
    fn a_day_keeps_its_date_on_both_sides_of_greenwich() {
        for midnight in [MIDNIGHT - 7 * HOUR, MIDNIGHT, MIDNIGHT + 8 * HOUR] {
            let span = AirSpan::new(midnight, midnight + 3 * DAY_SECS).unwrap();
            assert_eq!(span.days(), vec![20_000, 20_001, 20_002]);
        }
    }

    #[test]
    fn a_span_needs_an_end_after_its_start() {
        assert_eq!(AirSpan::new(5, 5), None);
        assert_eq!(
            AirSpan::new(MIDNIGHT, MIDNIGHT + 1).unwrap().days().len(),
            1
        );
    }
}
