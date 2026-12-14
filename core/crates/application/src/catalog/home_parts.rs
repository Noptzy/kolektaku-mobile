use std::sync::Arc;

use domain::error::SourceError;
use domain::media::MediaKind;

use super::SearchNotice;
use super::home_latest::{LatestMatching, latest_part};
use super::home_lists::catalog_part;
use super::home_part::HomePart;
use super::home_section::HomeSection;
use crate::ports::{Clock, HomeSnapshots, MetadataCatalog, SourceProvider, StoredHome};

const HOUR_SECS: u64 = 60 * 60;
const TOP_FRESH_SECS: u64 = 6 * HOUR_SECS;
const REST_FRESH_SECS: u64 = 12 * HOUR_SECS;
const LATEST_FRESH_SECS: u64 = 15 * 60;

pub fn fresh_for_secs(part: HomePart) -> u64 {
    match part {
        HomePart::Top => TOP_FRESH_SECS,
        HomePart::Rest => REST_FRESH_SECS,
        HomePart::Latest => LATEST_FRESH_SECS,
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct PartOutcome {
    pub sections: Vec<HomeSection>,
    pub notices: Vec<SearchNotice>,
    pub fetched_at_secs: u64,
    pub fresh: bool,
}

impl PartOutcome {
    fn from_stored(stored: StoredHome, fresh: bool, notices: Vec<SearchNotice>) -> Self {
        Self {
            sections: stored.sections,
            notices,
            fetched_at_secs: stored.fetched_at_secs,
            fresh,
        }
    }
}

pub struct HomeParts<C: MetadataCatalog, S: HomeSnapshots> {
    catalog: Arc<C>,
    matcher: Option<Arc<C>>,
    sources: Vec<Arc<dyn SourceProvider>>,
    snapshots: Arc<S>,
    clock: Arc<dyn Clock>,
}

impl<C: MetadataCatalog, S: HomeSnapshots> HomeParts<C, S> {
    pub fn new(
        catalog: Arc<C>,
        sources: Vec<Arc<dyn SourceProvider>>,
        snapshots: Arc<S>,
        clock: Arc<dyn Clock>,
    ) -> Self {
        Self {
            catalog,
            matcher: None,
            sources,
            snapshots,
            clock,
        }
    }

    pub fn with_matcher(mut self, matcher: Arc<C>) -> Self {
        self.matcher = Some(matcher);
        self
    }

    pub async fn stored(&self, kind: MediaKind, part: HomePart) -> Option<PartOutcome> {
        let stored = self.snapshots.read(kind, part).await.ok().flatten()?;
        let age = self.clock.now_secs().saturating_sub(stored.fetched_at_secs);
        let fresh = age < fresh_for_secs(part);
        Some(PartOutcome::from_stored(stored, fresh, Vec::new()))
    }

    pub async fn refresh(
        &self,
        kind: MediaKind,
        part: HomePart,
        force: bool,
    ) -> Result<PartOutcome, SourceError> {
        let stored = self.stored(kind, part).await;
        if let Some(outcome) = stored.clone().filter(|outcome| outcome.fresh && !force) {
            return Ok(outcome);
        }
        let now = self.clock.now_secs();
        match self.fetch(kind, part).await {
            Ok((sections, notices)) => {
                let keep = StoredHome {
                    sections: sections.clone(),
                    fetched_at_secs: now,
                };
                let _ = self.snapshots.write(kind, part, keep).await;
                Ok(PartOutcome {
                    sections,
                    notices,
                    fetched_at_secs: now,
                    fresh: true,
                })
            }
            Err(error) => match stored {
                Some(old) => Ok(PartOutcome {
                    fresh: false,
                    notices: vec![SearchNotice {
                        origin: None,
                        error,
                    }],
                    ..old
                }),
                None => Err(error),
            },
        }
    }

    pub async fn quick_latest(&self, kind: MediaKind) -> PartOutcome {
        let now = self.clock.now_secs();
        let matching = LatestMatching::SitesOnly;
        let latest = latest_part(self.catalog.as_ref(), &self.sources, kind, now, matching).await;
        PartOutcome {
            sections: latest.section.into_iter().collect(),
            notices: latest.notices,
            fetched_at_secs: now,
            fresh: false,
        }
    }

    async fn fetch(
        &self,
        kind: MediaKind,
        part: HomePart,
    ) -> Result<(Vec<HomeSection>, Vec<SearchNotice>), SourceError> {
        if part != HomePart::Latest {
            let sections = catalog_part(self.catalog.as_ref(), kind, part).await?;
            return Ok((sections, Vec::new()));
        }
        let now = self.clock.now_secs();
        let matching = LatestMatching::WithCatalog;
        let matcher = self.matcher.as_deref().unwrap_or(self.catalog.as_ref());
        let latest = latest_part(matcher, &self.sources, kind, now, matching).await;
        match (latest.answered, latest.first_error()) {
            (false, Some(error)) => Err(error),
            _ => Ok((latest.section.into_iter().collect(), latest.notices)),
        }
    }
}
