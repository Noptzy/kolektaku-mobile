use domain::film::{CrewMember, FilmFirm};
use serde::Deserialize;

use super::credits::PHOTO_SIZE;
use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::image_url;

pub const LOGO_SIZE: &str = "w300";
const CREATOR: &str = "Creator";
const DIRECTOR: &str = "Director";
const MOST_CREW: usize = 12;
const MOST_FIRMS: usize = 6;
const MAIN_JOBS: [&str; 11] = [
    CREATOR,
    DIRECTOR,
    "Screenplay",
    "Writer",
    "Story",
    "Novel",
    "Producer",
    "Original Music Composer",
    "Director of Photography",
    "Editor",
    "Executive Producer",
];

#[derive(Debug, Clone, Default, Deserialize)]
pub struct RawCrew {
    #[serde(default)]
    pub id: u64,
    pub name: Option<String>,
    pub job: Option<String>,
    #[serde(default)]
    pub jobs: Vec<RawJob>,
    pub profile_path: Option<String>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct RawJob {
    pub job: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RawFirm {
    #[serde(default)]
    pub id: u64,
    pub name: Option<String>,
    pub logo_path: Option<String>,
}

impl RawCrew {
    fn does(&self, wanted: &str) -> bool {
        let single = self.job.iter();
        let several = self.jobs.iter().filter_map(|entry| entry.job.as_ref());
        single.chain(several).any(|job| job == wanted)
    }
}

pub fn directors_of(raw: &[RawCrew]) -> Vec<String> {
    let mut names: Vec<String> = Vec::new();
    for person in raw.iter().filter(|person| person.does(DIRECTOR)) {
        if let Some(name) = written(person.name.clone()).filter(|name| !names.contains(name)) {
            names.push(name);
        }
    }
    names
}

pub fn crew_of(creators: Vec<RawCrew>, mut crew: Vec<RawCrew>) -> Vec<CrewMember> {
    crew.extend(creators.into_iter().map(|person| RawCrew {
        job: Some(CREATOR.into()),
        ..person
    }));
    let mut found: Vec<CrewMember> = Vec::new();
    for job in MAIN_JOBS {
        for person in crew.iter().filter(|person| person.does(job)) {
            if let Some(known) = found.iter_mut().find(|known| known.id == person.id) {
                if !known.jobs.iter().any(|name| name == job) {
                    known.jobs.push(job.into());
                }
                continue;
            }
            if let Some(name) = written(person.name.clone()) {
                found.push(CrewMember {
                    id: person.id,
                    name,
                    jobs: vec![job.into()],
                    photo_url: image_url(PHOTO_SIZE, person.profile_path.as_deref()),
                });
            }
        }
    }
    found.truncate(MOST_CREW);
    found
}

pub fn firms_of(raw: &[RawFirm], is_network: bool) -> Vec<FilmFirm> {
    raw.iter()
        .filter_map(|firm| {
            Some(FilmFirm {
                id: firm.id,
                name: written(firm.name.clone())?,
                logo_url: image_url(LOGO_SIZE, firm.logo_path.as_deref()),
                is_network,
            })
        })
        .take(MOST_FIRMS)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read<T: serde::de::DeserializeOwned>(json: &str) -> Vec<T> {
        serde_json::from_str(json).unwrap()
    }

    #[test]
    fn only_directors_are_kept_and_once() {
        let crew = read(
            r#"[{"name":"D","job":"Director"},{"name":"D","job":"Director"},
            {"name":"E","job":"Editor"},{"name":"F","jobs":[{"job":"Director"}]}]"#,
        );
        assert_eq!(directors_of(&crew), vec!["D", "F"]);
    }

    #[test]
    fn one_person_with_two_jobs_is_shown_once_and_small_jobs_are_left_out() {
        let crew = crew_of(
            read(r#"[{"id":9,"name":"Pencipta","profile_path":"/p.jpg"}]"#),
            read(
                r#"[{"id":1,"name":"Denis","job":"Screenplay"},{"id":1,"name":"Denis","job":"Director"},
                {"id":2,"name":"Stunts","job":"Stunts"},{"id":3,"name":"Hans","job":"Original Music Composer"}]"#,
            ),
        );
        let names: Vec<&str> = crew.iter().map(|one| one.name.as_str()).collect();
        assert_eq!(names, vec!["Pencipta", "Denis", "Hans"]);
        assert_eq!(crew[1].jobs, vec!["Director", "Screenplay"]);
        assert!(crew[0].photo_url.as_deref().unwrap().contains("/w185/"));
    }

    #[test]
    fn a_firm_may_have_no_logo_but_needs_a_name() {
        let raw = read(r#"[{"name":"HBO","logo_path":"/h.png"},{"name":"A"},{"name":" "}]"#);
        let firms = firms_of(&raw, true);
        assert_eq!(firms.len(), 2);
        assert!(firms[0].logo_url.is_some() && firms[1].logo_url.is_none());
        assert!(firms[0].is_network);
    }
}
