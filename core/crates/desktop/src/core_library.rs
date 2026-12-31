use bridge::api::{browse, detail, home, play, translate};
use bridge::dto::cards::{HomeSectionDto, MediaCardDto};
use bridge::dto::credits::MediaDetailDto;
use bridge::dto::discover::DiscoverFilterDto;
use bridge::dto::embed::EmbedPlaybackDto;
use bridge::dto::home::HomePartDto;
use bridge::dto::media::{MediaKindDto, MediaRefDto};
use bridge::error::BridgeError;

use crate::library::{Answer, EpisodeWish, Library};

const ANIME: MediaKindDto = MediaKindDto::Anime;

pub struct CoreLibrary;

async fn part(part: HomePartDto) -> Result<Vec<HomeSectionDto>, BridgeError> {
    match home::home_part(ANIME, part, false).await {
        Ok(found) if !found.sections.is_empty() => Ok(found.sections),
        Ok(_) => stored(part).await,
        Err(problem) => match stored(part).await {
            Ok(sections) if !sections.is_empty() => Ok(sections),
            _ => Err(problem),
        },
    }
}

async fn stored(part: HomePartDto) -> Result<Vec<HomeSectionDto>, BridgeError> {
    let kept = home::home_stored(ANIME, part).await?;
    Ok(kept.map(|found| found.sections).unwrap_or_default())
}

impl Library for CoreLibrary {
    fn home(&self) -> Answer<'_, Vec<HomeSectionDto>> {
        Box::pin(async {
            let mut sections = part(HomePartDto::Top).await?;
            sections.extend(part(HomePartDto::Rest).await.unwrap_or_default());
            Ok(sections)
        })
    }

    fn search(&self, query: String) -> Answer<'_, Vec<MediaCardDto>> {
        Box::pin(async move {
            let filter = DiscoverFilterDto {
                query: Some(query),
                ..DiscoverFilterDto::default()
            };
            Ok(browse::discover(ANIME, filter, 1).await?.cards)
        })
    }

    fn anime(&self, id: u64) -> Answer<'_, MediaDetailDto> {
        Box::pin(async move {
            detail::media_detail_glance(ANIME, MediaRefDto::catalog(id))
                .await?
                .and_then(|view| view.catalog)
                .map(|catalog| catalog.detail)
                .ok_or_else(|| BridgeError::not_found("anime"))
        })
    }

    fn translate(&self, text: String) -> Answer<'_, String> {
        Box::pin(async move {
            let done = translate::translate_texts(vec![text]).await?;
            done.texts
                .into_iter()
                .next()
                .ok_or_else(|| BridgeError::not_found("translation"))
        })
    }

    fn stream(&self, wish: EpisodeWish) -> Answer<'_, EmbedPlaybackDto> {
        Box::pin(async move {
            let anime = MediaRefDto::catalog(wish.anime);
            play::open_quick_episode(anime, wish.episode, wish.dubbed).await
        })
    }
}
