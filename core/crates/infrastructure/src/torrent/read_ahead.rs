pub const READ_AHEAD_BYTES: u64 = 256 * 1024 * 1024;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Pace {
    Pause,
    Resume,
    Keep,
}

pub fn pace(downloaded: u64, read_at: u64, paused: bool, window: u64) -> Pace {
    let ahead = downloaded.saturating_sub(read_at);
    if !paused && ahead > window {
        return Pace::Pause;
    }
    if paused && ahead < window / 2 {
        return Pace::Resume;
    }
    Pace::Keep
}

#[cfg(test)]
mod tests {
    use super::*;

    const WINDOW: u64 = 100;

    #[test]
    fn far_ahead_pauses_and_close_to_the_player_resumes() {
        assert_eq!(pace(250, 100, false, WINDOW), Pace::Pause);
        assert_eq!(pace(150, 100, false, WINDOW), Pace::Keep);
        assert_eq!(pace(180, 100, true, WINDOW), Pace::Keep);
        assert_eq!(pace(140, 100, true, WINDOW), Pace::Resume);
        assert_eq!(pace(10, 100, true, WINDOW), Pace::Resume);
    }
}
