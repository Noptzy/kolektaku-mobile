use std::collections::{HashMap, VecDeque};

use domain::media::{MediaId, MediaSummary, RelationType};
use serde::Deserialize;

use super::mapper::visible_summary;
use super::schema::{RawEdges, RawKind, RawSummary, lenient};

pub type NearSeason = RawSeason<RawSeason<RawFarSeason>>;
pub type FamilySeason = RawSeason<RawFarSeason>;

#[derive(Deserialize)]
pub struct RawSeason<T> {
    #[serde(flatten)]
    summary: RawSummary,
    relations: Option<RawEdges<RawLink<T>>>,
}

#[derive(Deserialize)]
pub struct RawFarSeason {
    id: MediaId,
    #[serde(rename = "type")]
    kind: RawKind,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", bound = "T: Deserialize<'de>")]
struct RawLink<T> {
    #[serde(default, deserialize_with = "lenient")]
    relation_type: Option<RelationType>,
    node: Option<T>,
}

fn linked<T>(links: Option<RawEdges<RawLink<T>>>) -> (Vec<T>, Vec<T>) {
    let (mut before, mut after) = (Vec::new(), Vec::new());
    for link in links.and_then(|links| links.edges).unwrap_or_default() {
        match (link.relation_type, link.node) {
            (Some(RelationType::Prequel), Some(node)) => before.push(node),
            (Some(RelationType::Sequel), Some(node)) => after.push(node),
            _ => {}
        }
    }
    (before, after)
}

fn anime_ids(seasons: Vec<RawFarSeason>) -> Vec<MediaId> {
    seasons
        .into_iter()
        .filter(|season| matches!(season.kind, RawKind::Anime))
        .map(|season| season.id)
        .collect()
}

struct Known {
    summary: Option<MediaSummary>,
    before: Vec<MediaId>,
    after: Vec<MediaId>,
}

#[derive(Default)]
pub struct SeasonPool {
    known: HashMap<MediaId, Known>,
}

impl SeasonPool {
    pub fn learn(&mut self, season: FamilySeason) {
        let (before, after) = linked(season.relations);
        self.keep(season.summary, anime_ids(before), anime_ids(after));
    }

    pub fn learn_near(&mut self, season: NearSeason) {
        let (before, after) = linked(season.relations);
        let before = self.neighbours(before);
        let after = self.neighbours(after);
        self.keep(season.summary, before, after);
    }

    fn neighbours(&mut self, seasons: Vec<FamilySeason>) -> Vec<MediaId> {
        let anime = seasons
            .into_iter()
            .filter(|season| matches!(season.summary.kind, RawKind::Anime));
        anime
            .map(|season| {
                let id = season.summary.id;
                self.learn(season);
                id
            })
            .collect()
    }

    fn keep(&mut self, summary: RawSummary, before: Vec<MediaId>, after: Vec<MediaId>) {
        let id = summary.id;
        let known = Known {
            summary: visible_summary(summary),
            before,
            after,
        };
        self.known.entry(id).or_insert(known);
    }

    pub fn chain_from(&self, start: MediaId) -> (Vec<MediaSummary>, Vec<MediaId>) {
        let mut places = vec![start];
        let mut waiting = VecDeque::from([start]);
        let mut missing = Vec::new();
        while let Some(id) = waiting.pop_front() {
            let Some(known) = self.known.get(&id) else {
                missing.push(id);
                continue;
            };
            if known.summary.is_none() {
                continue;
            }
            for (links, step) in [(&known.after, 1), (&known.before, 0)] {
                let new: Vec<MediaId> = links
                    .iter()
                    .filter(|link| !places.contains(link))
                    .copied()
                    .collect();
                let at = places.iter().position(|place| *place == id).unwrap_or(0) + step;
                waiting.extend(&new);
                places.splice(at..at, new);
            }
        }
        let seasons = places
            .iter()
            .filter_map(|id| self.known.get(id)?.summary.clone())
            .collect();
        (seasons, missing)
    }
}
