use std::sync::Arc;

use domain::error::SourceError;
use domain::media::MediaKind;

use super::SearchNotice;
use super::home_latest::{LatestMatching, latest_part};
use super::home_lists::catalog_part;
use super::home_part::HomePart;
use super::home_section::HomeSection;
use crate::ports::{Clock, MetadataCatalog, SourceProvider};

#[derive(Debug, Clone, PartialEq)]
pub struct HomeOutcome {
    pub sections: Vec<HomeSection>,
    pub notices: Vec<SearchNotice>,
}

pub struct HomeFeed<C: MetadataCatalog> {
    catalog: Arc<C>,
    sources: Vec<Arc<dyn SourceProvider>>,
    clock: Arc<dyn Clock>,
}

impl<C: MetadataCatalog + 'static> HomeFeed<C> {
    pub fn new(
        catalog: Arc<C>,
        sources: Vec<Arc<dyn SourceProvider>>,
        clock: Arc<dyn Clock>,
    ) -> Self {
        Self {
            catalog,
            sources,
            clock,
        }
    }

    pub async fn execute(&self, kind: MediaKind) -> Result<HomeOutcome, SourceError> {
        let catalog = self.catalog.as_ref();
        let (top, rest, latest) = tokio::join!(
            catalog_part(catalog, kind, HomePart::Top),
            catalog_part(catalog, kind, HomePart::Rest),
            latest_part(
                catalog,
                &self.sources,
                kind,
                self.clock.now_secs(),
                LatestMatching::WithCatalog,
            ),
        );
        let mut sections = Vec::new();
        let mut notices = Vec::new();
        let mut answered = latest.answered;
        for part in [top, rest] {
            match part {
                Ok(found) => {
                    answered = true;
                    sections.extend(found);
                }
                Err(error) => notices.push(SearchNotice {
                    origin: None,
                    error,
                }),
            }
        }
        sections.sort_by_key(|section| section.id as u8);
        notices.extend(latest.notices);
        if !answered {
            let error = notices
                .first()
                .map(|notice| notice.error.clone())
                .unwrap_or_else(|| SourceError::Unavailable("nothing answered".into()));
            return Err(error);
        }
        sections.extend(latest.section);
        Ok(HomeOutcome { sections, notices })
    }
}
