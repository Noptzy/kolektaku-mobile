#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum FilmShelf {
    #[default]
    Trending,
    Popular,
    TopRated,
    Newest,
}
