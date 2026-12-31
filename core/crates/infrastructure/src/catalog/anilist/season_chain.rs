use std::collections::HashSet;

use domain::error::SourceError;
use domain::media::{MediaId, MediaSummary};
use serde::Deserialize;
use serde_json::json;

use super::catalog::parse;
use super::family_name::family_name;
use super::graphql::GraphQl;
use super::queries::named_summary_fragment;
use super::season_links::{FamilySeason, NearSeason, SeasonPool};

const MAX_ROUNDS: usize = 8;
const MAX_SEASONS: usize = 60;
const NEAR: &str = "
  near: Page(page: 1, perPage: $perPage) {
    media(id_in: $ids, type: ANIME) {
      ...S
      relations { edges { relationType(version: 2) node {
        ...S
        relations { edges { relationType(version: 2) node { id type } } }
      } } }
    }
  }";
const FAMILY: &str = "
  family: Page(page: 1, perPage: 50) {
    media(search: $name, type: ANIME) {
      ...S
      relations { edges { relationType(version: 2) node { id type } } }
    }
  }";

#[derive(Deserialize)]
struct RawChainResponse {
    near: RawChainPage<NearSeason>,
    family: Option<RawChainPage<FamilySeason>>,
}

#[derive(Deserialize)]
struct RawChainPage<T> {
    media: Vec<T>,
}

async fn ask(
    graphql: &GraphQl,
    ids: &[MediaId],
    name: Option<&str>,
) -> Result<RawChainResponse, SourceError> {
    let numbers: Vec<u64> = ids.iter().map(|id| id.get()).collect();
    let mut variables = json!({ "ids": numbers, "perPage": numbers.len() });
    let (named, family) = match name {
        Some(name) => {
            variables["name"] = json!(name);
            (", $name: String", FAMILY)
        }
        None => ("", ""),
    };
    let query = format!(
        "\nquery SeasonChain($ids: [Int], $perPage: Int{named}) {{{NEAR}{family}\n}}{}",
        named_summary_fragment("S", false, false)
    );
    parse(graphql.run(&query, variables).await?, "seasons")
}

pub async fn fetch_season_chain(
    graphql: &GraphQl,
    start: MediaId,
    title: Option<&str>,
) -> Result<Vec<MediaSummary>, SourceError> {
    let name = title.map(family_name).filter(|name| !name.is_empty());
    let mut pool = SeasonPool::default();
    let mut asked = HashSet::from([start]);
    let mut waiting = vec![start];
    let mut seasons = Vec::new();
    for round in 0..MAX_ROUNDS {
        let name = name.as_deref().filter(|_| round == 0);
        let found = match ask(graphql, &waiting, name).await {
            Ok(found) => found,
            Err(error) if round == 0 => return Err(error),
            Err(_) => break,
        };
        for season in found.near.media {
            pool.learn_near(season);
        }
        for season in found.family.into_iter().flat_map(|page| page.media) {
            pool.learn(season);
        }
        let (chain, missing) = pool.chain_from(start);
        seasons = chain;
        waiting = missing.into_iter().filter(|id| asked.insert(*id)).collect();
        if waiting.is_empty() || seasons.len() >= MAX_SEASONS {
            break;
        }
    }
    Ok(seasons)
}
