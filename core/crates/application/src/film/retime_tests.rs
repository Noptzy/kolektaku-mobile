use super::*;

fn told(count: u64) -> Vec<Cue> {
    let mut at = 5_000;
    (0..count)
        .map(|one| {
            at += 1_500 + (one * one * 733 + one * 157) % 4_200;
            Cue {
                start_ms: at,
                end_ms: at + 1_200,
                text: format!("baris {one}"),
            }
        })
        .collect()
}

fn moved(lines: &[Cue], by: impl Fn(u64) -> f64) -> Vec<Cue> {
    lines
        .iter()
        .map(|cue| Cue {
            start_ms: by(cue.start_ms) as u64,
            end_ms: by(cue.end_ms) as u64,
            text: cue.text.clone(),
        })
        .collect()
}

fn furthest(one: &[Cue], other: &[Cue]) -> u64 {
    assert_eq!(one.len(), other.len());
    one.iter()
        .zip(other)
        .map(|(a, b)| a.start_ms.abs_diff(b.start_ms))
        .max()
        .unwrap()
}

#[test]
fn a_late_version_moves_to_the_guide() {
    let lines = told(400);
    let guide = moved(&lines, |at| at as f64 + 13_400.0);
    assert!(furthest(&retimed(&lines, &guide).unwrap(), &guide) < 60);
}

#[test]
fn extra_scenes_only_move_what_comes_after_them() {
    let lines = told(400);
    let cut = lines[200].start_ms;
    let guide = moved(&lines, |at| {
        at as f64 + if at >= cut { 95_000.0 } else { 0.0 }
    });
    let fixed = retimed(&lines, &guide).unwrap();
    let wrong = fixed
        .iter()
        .zip(&guide)
        .filter(|(a, b)| a.start_ms.abs_diff(b.start_ms) > 300)
        .count();
    assert!(wrong <= 4, "{wrong}");
}

#[test]
fn a_faster_video_is_followed() {
    let lines = told(400);
    let guide = moved(&lines, |at| at as f64 / PAL);
    assert!(furthest(&retimed(&lines, &guide).unwrap(), &guide) < 200);
}

#[test]
fn another_film_is_no_guide() {
    let guide: Vec<Cue> = moved(&told(900), |at| at as f64 * 1.37)
        .into_iter()
        .skip(300)
        .collect();
    assert!(retimed(&told(400), &guide).is_none());
    assert!(retimed(&told(10), &told(400)).is_none());
}

#[test]
fn timelines_are_told_apart() {
    let lines = told(300);
    let near = moved(&lines, |at| at as f64 + 200.0);
    let far = moved(&lines, |at| at as f64 + 9_300.0);
    assert!(same_timeline(&lines, &near));
    assert!(!same_timeline(&lines, &far));
}
