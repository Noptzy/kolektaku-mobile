mod catalog;
mod credits;
mod detail;
mod facts;
mod genres;
mod links;
mod listing;
mod makers;
mod people_names;
mod person;
mod profile;
mod ratings;
mod schedule;
mod titles;
mod url;

#[cfg(test)]
mod catalog_tests;
#[cfg(test)]
mod profile_tests;
#[cfg(test)]
mod schedule_tests;
#[cfg(test)]
mod titles_tests;

pub use schedule::ShowEpisode;
