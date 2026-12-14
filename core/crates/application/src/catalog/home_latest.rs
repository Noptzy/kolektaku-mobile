use std::sync::Arc;
use std::time::Duration;

use domain::error::SourceError;
use domain::media::MediaKind;
use domain::source::SourcePage;
use tokio::task::JoinSet;

use super::SearchNotice;
use super::compose::SiteItems;
use super::home_section::{HomeSection, HomeSectionId};
use super::site_feed::{HOME_TITLES_PER_SITE, cards_for_sites, site_only_cards};
use crate::ports::{MetadataCatalog, SourceProvider};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LatestMatching {
    WithCatalog,
    SitesOnly,
}

#[derive(Debug, Clone, PartialEq)]
pub struct LatestPart {
    pub section: Option<HomeSection>,
    pub notices: Vec<SearchNotice>,
    pub answered: bool,
}

impl LatestPart {
    pub fn first_error(&self) -> Option<SourceError> {
        self.notices.first().map(|notice| notice.error.clone())
    }
}

pub const QUICK_SITE_WAIT: Duration = Duration::from_secs(6);
pub const FULL_SITE_WAIT: Duration = Duration::from_secs(25);

async fn site_pages(
    sources: &[Arc<dyn SourceProvider>],
    wait: Duration,
) -> Vec<(usize, Result<SourcePage, SourceError>)> {
    let mut tasks = JoinSet::new();
    for (index, source) in sources.iter().enumerate() {
        let source = Arc::clone(source);
        tasks.spawn(async move { (index, source.latest(1).await) });
    }
    let mut answers = Vec::new();
    let gather = async {
        while let Some(Ok(answer)) = tasks.join_next().await {
            answers.push(answer);
        }
    };
    let _ = tokio::time::timeout(wait, gather).await;
    answers.sort_by_key(|(index, _)| *index);
    answers
}

pub async fn latest_part<C: MetadataCatalog>(
    catalog: &C,
    sources: &[Arc<dyn SourceProvider>],
    kind: MediaKind,
    now_secs: u64,
    matching: LatestMatching,
) -> LatestPart {
    let mut sites = Vec::new();
    let mut notices = Vec::new();
    let wait = match matching {
        LatestMatching::SitesOnly => QUICK_SITE_WAIT,
        LatestMatching::WithCatalog => FULL_SITE_WAIT,
    };
    for (index, answer) in site_pages(sources, wait).await {
        let info = sources[index].info();
        match answer {
            Ok(page) => sites.push((
                info.priority,
                SiteItems {
                    source: info.id.clone(),
                    items: page.items,
                },
            )),
            Err(error) => notices.push(SearchNotice {
                origin: Some(info.id.clone()),
                error,
            }),
        }
    }
    if sites.is_empty() {
        return LatestPart {
            section: None,
            notices,
            answered: false,
        };
    }
    sites.sort_by_key(|(priority, _)| *priority);
    let sites = sites.into_iter().map(|(_, site)| site).collect();
    let cards = match matching {
        LatestMatching::SitesOnly => site_only_cards(sites, now_secs, HOME_TITLES_PER_SITE),
        LatestMatching::WithCatalog => {
            let (cards, failure) =
                cards_for_sites(catalog, kind, sites, now_secs, HOME_TITLES_PER_SITE).await;
            notices.extend(failure.map(|error| SearchNotice {
                origin: None,
                error,
            }));
            cards
        }
    };
    LatestPart {
        section: Some(HomeSection {
            id: HomeSectionId::Latest,
            cards,
        }),
        notices,
        answered: true,
    }
}

#[cfg(test)]
#[path = "home_latest_tests.rs"]
mod tests;
