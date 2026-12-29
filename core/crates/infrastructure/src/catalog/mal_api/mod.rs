mod client;
mod mapper;
mod schema;

#[cfg(test)]
mod client_tests;

pub use client::MalClient;
pub use mapper::MalAnime;

use crate::config::Defaults;

pub const MAL_ID: &str = "myanimelist";

pub const DEFAULTS: Defaults = Defaults {
    id: MAL_ID,
    base_url: "https://api.myanimelist.net",
    api_url: None,
    priority: 2,
    allowed_hosts: &["api.myanimelist.net"],
    doh: false,
};
