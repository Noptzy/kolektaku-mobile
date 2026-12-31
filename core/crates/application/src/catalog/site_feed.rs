use domain::error::SourceError;
use domain::media::{MediaId, MediaKind, MediaSummary};
use domain::source::{SourceId, SourceItem};

use super::MediaCard;
use super::compose::SiteItems;
use super::compose_feed::compose_feed;
use crate::ports::MetadataCatalog;

pub const TITLES_PER_SITE: usize = 20;
pub const HOME_TITLES_PER_SITE: usize = 12;

fn unique_media(found: Vec<Vec<MediaSummary>>) -> Vec<MediaSummary> {
    let mut unique: Vec<MediaSummary> = Vec::new();
    for media in found.into_iter().flatten() {
        if !unique.iter().any(|known| known.id == media.id) {
            unique.push(media);
        }
    }
    unique
}

pub async fn cards_for_sites<C: MetadataCatalog>(
    catalog: &C,
    kind: MediaKind,
    mut sites: Vec<SiteItems>,
    now_secs: u64,
    per_site: usize,
) -> (Vec<MediaCard>, Option<SourceError>) {
    for site in &mut sites {
        site.items.truncate(per_site);
    }
    let titles: Vec<String> = sites
        .iter()
        .flat_map(|site| site.items.iter().map(|item| item.title.clone()))
        .collect();
    let (candidates, failure) = match catalog.match_titles(kind, &titles).await {
        Ok(found) => (unique_media(found), None),
        Err(error) => (Vec::new(), Some(error)),
    };
    (compose_feed(candidates, &sites, now_secs), failure)
}

pub async fn known_title_of<C: MetadataCatalog>(
    catalog: &C,
    kind: MediaKind,
    source: &SourceId,
    item: &SourceItem,
) -> Option<MediaId> {
    let site = SiteItems {
        source: source.clone(),
        items: vec![item.clone()],
    };
    let (cards, _) = cards_for_sites(catalog, kind, vec![site], 0, 1).await;
    cards.iter().find_map(|card| card.reference.catalog_id())
}

pub fn site_only_cards(
    mut sites: Vec<SiteItems>,
    now_secs: u64,
    per_site: usize,
) -> Vec<MediaCard> {
    for site in &mut sites {
        site.items.truncate(per_site);
    }
    compose_feed(Vec::new(), &sites, now_secs)
}
