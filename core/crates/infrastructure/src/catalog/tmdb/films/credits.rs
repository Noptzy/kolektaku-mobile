use domain::film::CastMember;
use serde::Deserialize;

use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::image_url;

const PHOTO_SIZE: &str = "w185";
const MOST_CAST: usize = 24;
const DIRECTOR: &str = "Director";

#[derive(Debug, Default, Deserialize)]
pub struct RawCredits {
    #[serde(default)]
    pub cast: Vec<RawCast>,
    #[serde(default)]
    pub crew: Vec<RawCrew>,
}

#[derive(Debug, Deserialize)]
pub struct RawCast {
    pub id: u64,
    pub name: Option<String>,
    pub character: Option<String>,
    pub profile_path: Option<String>,
    #[serde(default)]
    pub roles: Vec<RawRole>,
}

#[derive(Debug, Deserialize)]
pub struct RawRole {
    pub character: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RawCrew {
    pub name: Option<String>,
    pub job: Option<String>,
}

fn member(raw: RawCast) -> Option<CastMember> {
    let first_role = raw.roles.into_iter().next().and_then(|role| role.character);
    Some(CastMember {
        id: raw.id,
        name: written(raw.name)?,
        character: written(raw.character).or_else(|| written(first_role)),
        photo_url: image_url(PHOTO_SIZE, raw.profile_path.as_deref()),
    })
}

pub fn cast_of(raw: Vec<RawCast>) -> Vec<CastMember> {
    raw.into_iter().filter_map(member).take(MOST_CAST).collect()
}

pub fn directors_of(raw: Vec<RawCrew>) -> Vec<String> {
    let mut names: Vec<String> = Vec::new();
    for person in raw {
        let directs = person.job.as_deref() == Some(DIRECTOR);
        if let Some(name) = written(person.name).filter(|name| directs && !names.contains(name)) {
            names.push(name);
        }
    }
    names
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(json: &str) -> RawCredits {
        serde_json::from_str(json).unwrap()
    }

    #[test]
    fn movies_and_series_name_the_character_differently() {
        let credits = read(
            r#"{"cast":[{"id":1,"name":"A","character":"Paul","profile_path":"/a.jpg"},
            {"id":2,"name":"B","roles":[{"character":"Walter"}]},{"id":3,"name":" "}]}"#,
        );
        let cast = cast_of(credits.cast);
        assert_eq!(cast.len(), 2);
        assert_eq!(cast[0].character.as_deref(), Some("Paul"));
        assert!(
            cast[0]
                .photo_url
                .as_deref()
                .unwrap()
                .ends_with("/w185/a.jpg")
        );
        assert_eq!(cast[1].character.as_deref(), Some("Walter"));
    }

    #[test]
    fn only_directors_are_kept_and_once() {
        let credits = read(
            r#"{"crew":[{"name":"D","job":"Director"},{"name":"D","job":"Director"},
            {"name":"E","job":"Editor"}]}"#,
        );
        assert_eq!(directors_of(credits.crew), vec!["D"]);
    }
}
