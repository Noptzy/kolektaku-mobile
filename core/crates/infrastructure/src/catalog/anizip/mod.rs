mod episodes;
mod facts;
mod merge;
mod pictures;
mod scores;

pub use episodes::{
    fetch_mappings, kitsu_id, mappings_url, parse_episode_pictures, parse_kitsu_id,
    pictured_episodes,
};
pub use merge::merge_pictures;
pub use pictures::title_art;
