use domain::media::{MediaStanding, StandingBoard};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StandingBoardDto {
    Popular,
    Rated,
}

impl From<StandingBoard> for StandingBoardDto {
    fn from(board: StandingBoard) -> Self {
        match board {
            StandingBoard::Popular => Self::Popular,
            StandingBoard::Rated => Self::Rated,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct StandingDto {
    pub place: u32,
    pub board: StandingBoardDto,
    pub season: Option<String>,
    pub year: Option<u16>,
}

impl From<&MediaStanding> for StandingDto {
    fn from(standing: &MediaStanding) -> Self {
        Self {
            place: standing.place,
            board: standing.board.into(),
            season: standing.season.clone(),
            year: standing.year,
        }
    }
}
