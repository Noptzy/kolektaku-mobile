mod anipm;
mod beamcube;
mod cinesrc;
mod doh_hosts;
mod embed;
mod film_players;
pub mod nyaa;
mod opensubs;
pub mod registry;
pub mod seadex;
pub(crate) mod support;
mod torrent_indexes;
pub mod torrentio;

#[cfg(test)]
mod contract;
#[cfg(test)]
mod contract_failure_tests;
#[cfg(test)]
mod contract_tests;
#[cfg(test)]
mod registry_tests;

pub use doh_hosts::doh_hosts;
pub use film_players::{anime_player, film_defaults, film_players, subtitle_library};
pub use registry::{gogoanime, hianime, komikindo, komiku, kuramanime};
pub use support::share_page_cache;
pub use torrent_indexes::{torrent_defaults, torrent_indexes};
