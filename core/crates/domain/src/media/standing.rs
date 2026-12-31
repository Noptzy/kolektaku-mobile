use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum StandingBoard {
    Popular,
    Rated,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MediaStanding {
    pub place: u32,
    pub board: StandingBoard,
    pub season: Option<String>,
    pub year: Option<u16>,
}
