use super::*;

fn season(number: u32, first_episode: u32, days: &[i64]) -> TmdbSeason {
    TmdbSeason {
        number,
        overview: None,
        episodes: days
            .iter()
            .zip(first_episode..)
            .map(|(day, number)| TmdbEpisode {
                number,
                day: Some(*day),
                title: None,
                still_url: None,
                overview: None,
                minutes: None,
                score: None,
            })
            .collect(),
    }
}

fn airings(days: &[i64]) -> Vec<Airing> {
    days.iter()
        .zip(1..)
        .map(|(day, number)| Airing { number, day: *day })
        .collect()
}

fn slots(aligned: &[AlignedEpisode]) -> Vec<(u32, u32, u32)> {
    aligned
        .iter()
        .map(|item| (item.number, item.season.number, item.episode.number))
        .collect()
}

#[test]
fn a_second_season_starts_again_at_its_first_episode() {
    let seasons = [season(1, 1, &[10, 17]), season(2, 1, &[100, 107])];
    let aligned = align(&airings(&[100, 107]), &seasons);
    assert_eq!(slots(&aligned), vec![(1, 2, 1), (2, 2, 2)]);
}

#[test]
fn a_second_season_inside_one_long_season_keeps_the_right_episodes() {
    let seasons = [season(1, 1, &[10, 17, 100, 107])];
    let aligned = align(&airings(&[100, 107]), &seasons);
    assert_eq!(slots(&aligned), vec![(1, 1, 3), (2, 1, 4)]);
}

#[test]
fn a_whole_run_may_cross_several_seasons() {
    let seasons = [season(1, 1, &[10, 17]), season(2, 1, &[24, 31])];
    let aligned = align(&airings(&[10, 17, 24, 31]), &seasons);
    assert_eq!(aligned.len(), 4);
    assert_eq!(slots(&aligned)[2], (3, 2, 1));
}

#[test]
fn a_different_time_zone_moves_every_episode_by_the_same_day() {
    let seasons = [season(1, 1, &[11, 18, 25])];
    let aligned = align(&airings(&[10, 17, 24]), &seasons);
    assert_eq!(aligned.len(), 3);
}

#[test]
fn episodes_released_together_pair_in_order_only_when_the_counts_agree() {
    let together = [season(1, 1, &[10, 10, 10])];
    let aligned = align(&airings(&[10, 10, 10]), &together);
    assert_eq!(slots(&aligned), vec![(1, 1, 1), (2, 1, 2), (3, 1, 3)]);
    let merged = [season(1, 1, &[10, 17])];
    let aligned = align(&airings(&[10, 10, 17]), &merged);
    assert_eq!(slots(&aligned), vec![(3, 1, 2)]);
}

#[test]
fn unrelated_dates_match_nothing() {
    assert!(align(&airings(&[500]), &[season(1, 1, &[10])]).is_empty());
    assert!(align(&[], &[season(1, 1, &[10])]).is_empty());
    assert!(align(&airings(&[10]), &[]).is_empty());
}

#[test]
fn only_seasons_that_overlap_the_run_are_needed() {
    let spans = [(1, 0), (2, 100), (3, 200)].map(|(number, starts)| SeasonSpan { number, starts });
    assert_eq!(seasons_on_air(&spans, &airings(&[100, 150])), vec![2]);
    assert_eq!(seasons_on_air(&spans, &airings(&[50, 250])), vec![1, 2, 3]);
    assert!(seasons_on_air(&spans, &[]).is_empty());
}
