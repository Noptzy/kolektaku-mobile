use domain::error::SourceError;
use domain::film::{FilmKind, FilmMakerKind, FilmProfile, FilmWork};
use domain::media::FactKind;
use serde::Deserialize;

use super::links::official_link;
use super::listing::map_page;
use super::makers::LOGO_SIZE;
use super::person::{RawPerson, facts_from, map_person};
use super::url::{firm_url, firm_works_url, person_url};
use crate::catalog::tmdb::TmdbClient;
use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::{ENGLISH, INDONESIAN, image_url};

const STUDIO: &str = "studio";
const NETWORK: &str = "network";

#[derive(Debug, Deserialize)]
struct RawMaker {
    id: u64,
    name: Option<String>,
    logo_path: Option<String>,
    headquarters: Option<String>,
    homepage: Option<String>,
}

fn nameless() -> SourceError {
    SourceError::MarkupChanged("profil tanpa nama".into())
}

impl TmdbClient {
    pub(super) async fn film_maker(
        &self,
        kind: FilmMakerKind,
        id: u64,
    ) -> Result<FilmProfile, SourceError> {
        match kind {
            FilmMakerKind::Person => self.person(id).await,
            FilmMakerKind::Studio => self.firm(id, false).await,
            FilmMakerKind::Network => self.firm(id, true).await,
        }
    }

    async fn person(&self, id: u64) -> Result<FilmProfile, SourceError> {
        let (person, english) = tokio::join!(
            self.read::<RawPerson>(person_url(self.base(), id, INDONESIAN)),
            self.read::<RawPerson>(person_url(self.base(), id, ENGLISH)),
        );
        map_person(person?, english.ok()).ok_or_else(nameless)
    }

    async fn firm(&self, id: u64, network: bool) -> Result<FilmProfile, SourceError> {
        let works = async |kind| {
            let url = firm_works_url(self.base(), kind, network, id);
            Ok::<_, SourceError>(map_page(self.named_page(url).await?, kind).cards)
        };
        let movies = async {
            match network {
                true => Ok(Vec::new()),
                false => works(FilmKind::Movie).await,
            }
        };
        let (firm, movies, series) = tokio::join!(
            self.read::<RawMaker>(firm_url(self.base(), network, id)),
            movies,
            works(FilmKind::Series),
        );
        let firm = firm?;
        let sort = if network { NETWORK } else { STUDIO };
        let cards = match (movies, series) {
            (Err(error), Err(_)) => return Err(error),
            (movies, series) => movies.into_iter().chain(series).flatten(),
        };
        Ok(FilmProfile {
            id: firm.id,
            name: written(firm.name).ok_or_else(nameless)?,
            image_url: image_url(LOGO_SIZE, firm.logo_path.as_deref()),
            about: String::new(),
            facts: facts_from([
                (FactKind::StudioType, Some(sort.into())),
                (FactKind::Headquarters, firm.headquarters),
            ]),
            links: official_link(firm.homepage).into_iter().collect(),
            works: cards
                .map(|card| FilmWork {
                    card,
                    part: None,
                    job: None,
                })
                .collect(),
        })
    }
}
