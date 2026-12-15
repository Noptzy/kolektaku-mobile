mod fetch_logo;
mod icon_links;

pub use fetch_logo::{LOGO_KEEP_SECS, find_logo};
pub use icon_links::{IconCandidate, best_icon, page_icons};
