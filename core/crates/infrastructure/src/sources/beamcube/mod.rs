mod page;
mod player;
mod subtitles;
mod urls;

#[cfg(test)]
mod player_tests;

pub use player::BeamcubePlayer;

use crate::config::Defaults;

pub const BEAMCUBE_ID: &str = "beamcube";

pub const DEFAULTS: Defaults = Defaults {
    id: BEAMCUBE_ID,
    base_url: "https://embed.beamcube.top",
    api_url: None,
    priority: 1,
    allowed_hosts: &["embed.beamcube.top"],
    doh: false,
};
