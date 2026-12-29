use std::collections::BTreeMap;

use super::mapping::Airing;
use crate::catalog::tmdb::{SeasonSpan, TmdbEpisode, TmdbSeason};

const DAY_SHIFTS: [i64; 3] = [0, 1, -1];

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AlignedEpisode<'a> {
    pub number: u32,
    pub season: &'a TmdbSeason,
    pub episode: &'a TmdbEpisode,
}

pub fn seasons_on_air(spans: &[SeasonSpan], airings: &[Airing]) -> Vec<u32> {
    let days = airings.iter().map(|airing| airing.day);
    let (Some(first), Some(last)) = (days.clone().min(), days.max()) else {
        return Vec::new();
    };
    spans
        .iter()
        .enumerate()
        .filter(|(index, span)| {
            let ends = spans.get(index + 1).map_or(i64::MAX, |next| next.starts);
            span.starts <= last + 1 && ends > first
        })
        .map(|(_, span)| span.number)
        .collect()
}

fn on_day(seasons: &[TmdbSeason]) -> BTreeMap<i64, Vec<(&TmdbSeason, &TmdbEpisode)>> {
    let mut days: BTreeMap<i64, Vec<(&TmdbSeason, &TmdbEpisode)>> = BTreeMap::new();
    for season in seasons {
        for episode in &season.episodes {
            if let Some(day) = episode.day {
                days.entry(day).or_default().push((season, episode));
            }
        }
    }
    for listed in days.values_mut() {
        listed.sort_by_key(|(season, episode)| (season.number, episode.number));
    }
    days
}

fn align_shifted<'a>(
    airings: &BTreeMap<i64, Vec<u32>>,
    listed: &BTreeMap<i64, Vec<(&'a TmdbSeason, &'a TmdbEpisode)>>,
    shift: i64,
) -> Vec<AlignedEpisode<'a>> {
    let mut aligned = Vec::new();
    for (day, numbers) in airings {
        let Some(found) = listed.get(&(day + shift)) else {
            continue;
        };
        if found.len() != numbers.len() {
            continue;
        }
        for (number, (season, episode)) in numbers.iter().zip(found) {
            aligned.push(AlignedEpisode {
                number: *number,
                season,
                episode,
            });
        }
    }
    aligned.sort_by_key(|item| item.number);
    aligned
}

pub fn align<'a>(airings: &[Airing], seasons: &'a [TmdbSeason]) -> Vec<AlignedEpisode<'a>> {
    let mut wanted: BTreeMap<i64, Vec<u32>> = BTreeMap::new();
    for airing in airings {
        wanted.entry(airing.day).or_default().push(airing.number);
    }
    for numbers in wanted.values_mut() {
        numbers.sort_unstable();
    }
    let listed = on_day(seasons);
    let mut best = Vec::new();
    for shift in DAY_SHIFTS {
        let aligned = align_shifted(&wanted, &listed, shift);
        if aligned.len() > best.len() {
            best = aligned;
        }
    }
    best
}

#[cfg(test)]
mod tests;
