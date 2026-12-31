mod availability;
mod client;
mod films;
mod images;
mod model;
mod schema;
mod search;
mod season;
mod title;
mod url;

#[cfg(test)]
mod client_tests;

pub use client::TmdbClient;
pub use films::ShowEpisode;
pub use model::{SeasonSpan, TmdbEpisode, TmdbFound, TmdbRef, TmdbSeason, TmdbTitle};
pub use season::with_titles_from;

use crate::config::Defaults;

pub const TMDB_ID: &str = "tmdb";

pub const DEFAULTS: Defaults = Defaults {
    id: TMDB_ID,
    base_url: "https://api.themoviedb.org",
    api_url: None,
    priority: 1,
    allowed_hosts: &["api.themoviedb.org"],
    doh: false,
};
