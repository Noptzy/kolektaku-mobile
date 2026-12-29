use std::collections::HashMap;

use domain::media::EpisodeInfo;

const FEWEST_SCORES: usize = 3;
const MOST_REPEATS: usize = 2;
const REPEAT_SHARE: usize = 10;

fn hundredths(score: f64) -> i64 {
    (score * 100.0).round() as i64
}

fn are_weak(scores: &[f64]) -> bool {
    let mut seen: HashMap<i64, usize> = HashMap::new();
    for score in scores {
        *seen.entry(hundredths(*score)).or_default() += 1;
    }
    let repeats = seen.into_values().max().unwrap_or(0);
    scores.len() < FEWEST_SCORES
        || (repeats > MOST_REPEATS && repeats * REPEAT_SHARE > scores.len())
}

pub fn drop_weak_scores(episodes: &mut [EpisodeInfo]) {
    let scores: Vec<f64> = episodes.iter().filter_map(|one| one.score).collect();
    if are_weak(&scores) {
        for episode in episodes {
            episode.score = None;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kept(scores: &[f64]) -> usize {
        let mut episodes: Vec<EpisodeInfo> = scores
            .iter()
            .map(|score| {
                let mut episode = EpisodeInfo::new(1.0, "A");
                episode.score = Some(*score);
                episode
            })
            .collect();
        drop_weak_scores(&mut episodes);
        episodes.iter().filter(|one| one.score.is_some()).count()
    }

    #[test]
    fn scores_of_many_voters_stay() {
        assert_eq!(kept(&[8.14, 8.27, 8.69, 8.58, 8.29, 8.8, 8.8]), 7);
    }

    #[test]
    fn the_same_score_over_and_over_means_one_voter() {
        let lone = [6.45, 5.09, 5.09, 3.83, 6.64, 2.79, 5.09, 5.09, 2.79];
        assert_eq!(kept(&lone), 0);
    }

    #[test]
    fn a_long_run_may_repeat_a_score_now_and_then() {
        let long: Vec<f64> = (0..200)
            .map(|at| 7.0 + f64::from(at % 50) / 100.0)
            .collect();
        assert_eq!(kept(&long), 200);
    }

    #[test]
    fn a_show_with_hardly_any_scores_shows_none() {
        assert_eq!(kept(&[5.09, 8.2]), 0);
    }
}
