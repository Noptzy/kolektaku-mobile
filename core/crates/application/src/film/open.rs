use std::sync::Arc;

use domain::error::SourceError;
use domain::film::FilmTarget;
use domain::stream::EmbedPlayback;

use crate::ports::FilmPlayer;

pub struct OpenFilm {
    players: Vec<Arc<dyn FilmPlayer>>,
}

impl OpenFilm {
    pub fn new(players: Vec<Arc<dyn FilmPlayer>>) -> Self {
        Self { players }
    }

    pub async fn execute(
        &self,
        target: FilmTarget,
        attempt: u32,
    ) -> Result<EmbedPlayback, SourceError> {
        let mut problem = SourceError::NotFound("film".into());
        let count = self.players.len();
        for step in 0..count {
            let player = &self.players[(attempt as usize + step) % count];
            match player.open(target).await {
                Ok(playback) => return Ok(playback),
                Err(SourceError::NotFound(_)) => {}
                Err(error) => problem = error,
            }
        }
        Err(problem)
    }
}

#[cfg(test)]
mod tests {
    use domain::film::FilmRef;
    use domain::stream::EmbedPage;

    use super::*;
    use crate::ports::BoxFuture;

    struct Player(Result<&'static str, SourceError>);

    impl FilmPlayer for Player {
        fn open(&self, _target: FilmTarget) -> BoxFuture<'_, Result<EmbedPlayback, SourceError>> {
            let answer = self.0.clone().map(|name| EmbedPlayback {
                page: EmbedPage {
                    html: name.into(),
                    allowed_hosts: Vec::new(),
                    frame_script: String::new(),
                },
                subtitles: Vec::new(),
            });
            Box::pin(async move { answer })
        }
    }

    async fn open(players: Vec<Player>, attempt: u32) -> Result<String, SourceError> {
        let players = players
            .into_iter()
            .map(|player| Arc::new(player) as Arc<dyn FilmPlayer>)
            .collect();
        let movie = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        OpenFilm::new(players)
            .execute(movie, attempt)
            .await
            .map(|playback| playback.page.html)
    }

    fn missing() -> Player {
        Player(Err(SourceError::NotFound("film".into())))
    }

    #[tokio::test]
    async fn every_new_attempt_starts_with_the_next_player() {
        let both = || vec![Player(Ok("satu")), Player(Ok("dua"))];
        assert_eq!(open(both(), 0).await.unwrap(), "satu");
        assert_eq!(open(both(), 1).await.unwrap(), "dua");
        assert_eq!(open(both(), 2).await.unwrap(), "satu");
    }

    #[tokio::test]
    async fn a_player_without_the_film_is_passed_over() {
        assert_eq!(
            open(vec![missing(), Player(Ok("dua"))], 0).await.unwrap(),
            "dua"
        );
        assert_eq!(
            open(vec![Player(Ok("satu")), missing()], 1).await.unwrap(),
            "satu"
        );
    }

    #[tokio::test]
    async fn a_passing_problem_is_told_before_a_missing_film() {
        let busy = Player(Err(SourceError::Unavailable("sibuk".into())));
        let answer = open(vec![busy, missing()], 0).await;
        assert!(matches!(answer, Err(SourceError::Unavailable(_))));
        let answer = open(vec![missing(), missing()], 0).await;
        assert!(matches!(answer, Err(SourceError::NotFound(_))));
        let answer = open(Vec::new(), 3).await;
        assert!(matches!(answer, Err(SourceError::NotFound(_))));
    }
}
