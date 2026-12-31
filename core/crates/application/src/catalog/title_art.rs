use std::sync::Arc;

use domain::media::{TitleArt, TitleTarget};

use crate::ports::TitleArtSource;

pub struct FindTitleArt {
    source: Arc<dyn TitleArtSource>,
}

impl FindTitleArt {
    pub fn new(source: Arc<dyn TitleArtSource>) -> Self {
        Self { source }
    }

    pub async fn execute(&self, target: TitleTarget) -> TitleArt {
        self.source.art(target).await.unwrap_or_default()
    }
}

#[cfg(test)]
mod tests {
    use domain::error::SourceError;
    use domain::film::FilmRef;
    use domain::media::TitleLogo;

    use super::*;
    use crate::ports::BoxFuture;

    struct FakeArt(Result<TitleArt, SourceError>);

    impl TitleArtSource for FakeArt {
        fn art(&self, _target: TitleTarget) -> BoxFuture<'_, Result<TitleArt, SourceError>> {
            Box::pin(async { self.0.clone() })
        }
    }

    async fn found(answer: Result<TitleArt, SourceError>) -> TitleArt {
        FindTitleArt::new(Arc::new(FakeArt(answer)))
            .execute(TitleTarget::Film(FilmRef::movie(1)))
            .await
    }

    #[tokio::test]
    async fn the_pictures_of_a_title_are_passed_on() {
        let art = TitleArt {
            logo: Some(TitleLogo {
                url: "logo".into(),
                ratio: 2.5,
            }),
            wides: vec!["wide".into()],
            posters: vec!["poster".into()],
        };
        assert_eq!(found(Ok(art.clone())).await, art);
    }

    #[tokio::test]
    async fn a_failure_leaves_the_title_without_pictures() {
        let answer = found(Err(SourceError::Unavailable("mati".into()))).await;
        assert_eq!(answer, TitleArt::default());
    }
}
