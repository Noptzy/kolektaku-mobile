use domain::film::{FilmKind, FilmProfile, FilmWork};
use domain::media::{FactKind, ProfileFact};
use serde::Deserialize;

use super::links::{RawIds, person_links};
use super::listing::RawFilm;
use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::image_url;

const FACE_SIZE: &str = "h632";
const NOT_ACTED: [u32; 2] = [10767, 10763];

#[derive(Debug, Deserialize)]
pub struct RawPerson {
    pub id: u64,
    pub name: Option<String>,
    pub biography: Option<String>,
    pub birthday: Option<String>,
    pub deathday: Option<String>,
    pub place_of_birth: Option<String>,
    pub known_for_department: Option<String>,
    pub profile_path: Option<String>,
    pub homepage: Option<String>,
    pub external_ids: Option<RawIds>,
    #[serde(default)]
    pub combined_credits: RawWorks,
}

#[derive(Debug, Default, Deserialize)]
pub struct RawWorks {
    #[serde(default)]
    pub cast: Vec<RawWork>,
    #[serde(default)]
    pub crew: Vec<RawWork>,
}

#[derive(Debug, Deserialize)]
pub struct RawWork {
    pub media_type: String,
    pub character: Option<String>,
    pub job: Option<String>,
    #[serde(flatten)]
    pub film: RawFilm,
}

impl RawWork {
    fn is(&self, other: &Self) -> bool {
        self.film.id == other.film.id && self.media_type == other.media_type
    }

    fn kind(&self) -> Option<FilmKind> {
        match self.media_type.as_str() {
            "movie" => Some(FilmKind::Movie),
            "tv" => Some(FilmKind::Series),
            _ => None,
        }
    }

    fn into_work(self) -> Option<FilmWork> {
        let kind = self.kind()?;
        let shown = self.film.poster_path.is_some() || self.film.backdrop_path.is_some();
        let talk = NOT_ACTED.iter().any(|id| self.film.genre_ids.contains(id));
        if talk || !shown {
            return None;
        }
        Some(FilmWork {
            card: self.film.into_card(kind)?,
            part: written(self.character),
            job: written(self.job),
        })
    }
}

fn works_of(raw: RawWorks, english: Option<&RawWorks>) -> Vec<FilmWork> {
    let mut found: Vec<FilmWork> = Vec::new();
    for mut work in raw.cast.into_iter().chain(raw.crew) {
        let mut others = english
            .into_iter()
            .flat_map(|works| works.cast.iter().chain(&works.crew));
        let other = others
            .find(|other| other.is(&work))
            .map(|other| &other.film);
        work.film.take_name(other);
        let Some(work) = work.into_work() else {
            continue;
        };
        let same = |known: &&mut FilmWork| known.card.reference == work.card.reference;
        match found.iter_mut().find(same) {
            Some(known) => {
                known.part = known.part.take().or(work.part);
                known.job = known.job.take().or(work.job);
            }
            None => found.push(work),
        }
    }
    found
}

pub fn facts_from<const N: usize>(facts: [(FactKind, Option<String>); N]) -> Vec<ProfileFact> {
    facts
        .into_iter()
        .filter_map(|(kind, value)| {
            let value = written(value)?;
            Some(ProfileFact { kind, value })
        })
        .collect()
}

pub fn map_person(raw: RawPerson, english: Option<RawPerson>) -> Option<FilmProfile> {
    let works = works_of(
        raw.combined_credits,
        english.as_ref().map(|person| &person.combined_credits),
    );
    let (name, about) = english.map_or((None, None), |one| (one.name, one.biography));
    let name = written(name).or_else(|| written(raw.name))?;
    let about = written(raw.biography).or_else(|| written(about));
    Some(FilmProfile {
        id: raw.id,
        name,
        image_url: image_url(FACE_SIZE, raw.profile_path.as_deref()),
        about: about.unwrap_or_default(),
        facts: facts_from([
            (FactKind::Occupations, raw.known_for_department),
            (FactKind::Birthday, raw.birthday),
            (FactKind::Died, raw.deathday),
            (FactKind::HomeTown, raw.place_of_birth),
        ]),
        links: person_links(raw.homepage, raw.external_ids),
        works,
    })
}
