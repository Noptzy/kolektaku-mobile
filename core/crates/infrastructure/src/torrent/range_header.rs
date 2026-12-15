#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ByteRange {
    pub start: u64,
    pub end: u64,
}

impl ByteRange {
    pub fn len(&self) -> u64 {
        self.end - self.start + 1
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Wanted {
    Whole,
    Part(ByteRange),
    Unsatisfiable,
}

pub fn wanted(header: Option<&str>, len: u64) -> Wanted {
    let Some(spec) = header.and_then(|value| value.trim().strip_prefix("bytes=")) else {
        return Wanted::Whole;
    };
    let first = spec.split(',').next().unwrap_or_default().trim();
    let Some((from, to)) = first.split_once('-') else {
        return Wanted::Unsatisfiable;
    };
    let range = match (from.trim().parse::<u64>(), to.trim().parse::<u64>()) {
        (Ok(start), Ok(end)) => Some((start, end.min(len.saturating_sub(1)))),
        (Ok(start), Err(_)) if to.trim().is_empty() => Some((start, len.saturating_sub(1))),
        (Err(_), Ok(suffix)) if from.trim().is_empty() && suffix > 0 => {
            Some((len.saturating_sub(suffix), len.saturating_sub(1)))
        }
        _ => None,
    };
    match range {
        Some((start, end)) if len > 0 && start <= end && start < len => {
            Wanted::Part(ByteRange { start, end })
        }
        _ => Wanted::Unsatisfiable,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn part(start: u64, end: u64) -> Wanted {
        Wanted::Part(ByteRange { start, end })
    }

    #[test]
    fn ranges_from_the_player_are_understood() {
        assert_eq!(wanted(None, 1000), Wanted::Whole);
        assert_eq!(wanted(Some("bytes=0-"), 1000), part(0, 999));
        assert_eq!(wanted(Some("bytes=100-199"), 1000), part(100, 199));
        assert_eq!(wanted(Some("bytes=900-5000"), 1000), part(900, 999));
        assert_eq!(wanted(Some("bytes=-100"), 1000), part(900, 999));
        assert_eq!(
            ByteRange {
                start: 100,
                end: 199
            }
            .len(),
            100
        );
    }

    #[test]
    fn impossible_ranges_are_refused() {
        assert_eq!(wanted(Some("bytes=1000-"), 1000), Wanted::Unsatisfiable);
        assert_eq!(wanted(Some("bytes=5-2"), 1000), Wanted::Unsatisfiable);
        assert_eq!(wanted(Some("bytes=abc"), 1000), Wanted::Unsatisfiable);
        assert_eq!(wanted(Some("bytes=0-"), 0), Wanted::Unsatisfiable);
    }
}
