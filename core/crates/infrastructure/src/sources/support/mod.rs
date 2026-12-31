mod adult;
mod chapter_image;
mod fetch;
mod html;
mod moved_hosts;
mod page_cache;
mod parallel;
mod percent;
mod recorded;
mod slug;

pub use adult::{is_adult_genre, is_adult_label};
pub use chapter_image::image_of;
pub use fetch::{PageFetcher, share_page_cache};
pub use html::{absolute_url, collapse, first_number, known_text, selector, text_of};
pub use parallel::fetch_all;
pub use percent::percent_decode;
pub use recorded::from_a_cinema;
pub use slug::{is_slug, slug_in};
