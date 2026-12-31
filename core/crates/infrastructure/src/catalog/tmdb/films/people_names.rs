use super::credits::{RawCast, RawCredits};
use super::makers::RawCrew;
use crate::catalog::tmdb::title::is_readable;

trait Named {
    fn id(&self) -> u64;
    fn name(&mut self) -> &mut Option<String>;
    fn known_name(&self) -> Option<&str>;
}

macro_rules! named {
    ($($person:ty),*) => {$(
        impl Named for $person {
            fn id(&self) -> u64 {
                self.id
            }

            fn name(&mut self) -> &mut Option<String> {
                &mut self.name
            }

            fn known_name(&self) -> Option<&str> {
                self.name.as_deref()
            }
        }
    )*};
}

named!(RawCast, RawCrew);

fn foreign(person: &impl Named) -> bool {
    person.known_name().is_some_and(|name| !is_readable(name))
}

fn rename<T: Named>(people: &mut [T], english: &[T]) {
    for person in people.iter_mut().filter(|person| foreign(*person)) {
        let mut others = english.iter().filter(|other| other.id() == person.id());
        if let Some(name) = others.find_map(|other| other.known_name()) {
            *person.name() = Some(name.to_owned());
        }
    }
}

impl RawCredits {
    pub fn lacks_names(&self) -> bool {
        self.cast.iter().any(foreign) || self.crew.iter().any(foreign)
    }

    pub fn named_like(&mut self, english: &Self) {
        rename(&mut self.cast, &english.cast);
        rename(&mut self.crew, &english.crew);
    }
}

pub fn name_crew(people: &mut [RawCrew], english: &[RawCrew]) {
    rename(people, english);
}
