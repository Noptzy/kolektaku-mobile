mod player;

pub use player::AnipmPlayer;

use crate::config::Defaults;

pub const ANIPM_ID: &str = "anipm";

pub const DEFAULTS: Defaults = Defaults {
    id: ANIPM_ID,
    base_url: "https://ani.pm",
    api_url: None,
    priority: 1,
    allowed_hosts: &["ani.pm", "anipm.pk", "ani.nz", "ani.vg"],
    doh: false,
};
