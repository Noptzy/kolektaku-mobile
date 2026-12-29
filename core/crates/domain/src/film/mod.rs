mod card;
mod detail;
mod playback;
mod progress;
mod reference;
mod shelf;

pub use card::{FilmCard, FilmPage};
pub use detail::{FilmDetail, FilmEpisode, FilmSeason};
pub use playback::{EmbedPage, FilmPlayback};
pub use progress::FilmProgress;
pub use reference::{FilmKind, FilmRef, FilmSpot, FilmTarget};
pub use shelf::FilmShelf;
