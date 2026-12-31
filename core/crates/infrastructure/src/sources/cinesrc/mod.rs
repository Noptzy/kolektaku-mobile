mod player;
mod subtitles;

pub use player::CinesrcPlayer;

use crate::config::Defaults;

pub const CINESRC_ID: &str = "cinesrc";

pub const DEFAULTS: Defaults = Defaults {
    id: CINESRC_ID,
    base_url: "https://cinesrc.st",
    api_url: None,
    priority: 2,
    allowed_hosts: &["cinesrc.st"],
    doh: false,
};
