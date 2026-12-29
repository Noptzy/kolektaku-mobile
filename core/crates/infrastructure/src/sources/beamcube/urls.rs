use domain::film::{FilmKind, FilmTarget};

const OPTIONS: &str = "autoplay=1&sub=off&next=0&episodes=0";

fn path_of(target: FilmTarget) -> String {
    let folder = match target.reference.kind {
        FilmKind::Movie => "movie",
        FilmKind::Series => "tv",
    };
    let id = target.reference.id;
    match target.spot {
        Some(spot) => format!("embed/{folder}/{id}/{}/{}", spot.season, spot.episode),
        None => format!("embed/{folder}/{id}"),
    }
}

pub fn embed_url(base: &str, target: FilmTarget) -> String {
    format!("{base}/{}?{OPTIONS}", path_of(target))
}

pub fn availability_url(base: &str, target: FilmTarget) -> String {
    format!("{base}/{}.json", path_of(target))
}

pub fn subtitles_url(base: &str, imdb: &str, target: FilmTarget) -> String {
    let spot = target
        .spot
        .map(|spot| format!("&s={}&e={}", spot.season, spot.episode))
        .unwrap_or_default();
    format!("{base}/api/subs?id={imdb}{spot}")
}

#[cfg(test)]
mod tests {
    use domain::film::{FilmRef, FilmSpot};

    use super::*;

    const BASE: &str = "https://embed.beamcube.top";

    fn episode() -> FilmTarget {
        let spot = FilmSpot {
            season: 2,
            episode: 5,
        };
        FilmTarget::new(FilmRef::series(1396), Some(spot)).unwrap()
    }

    #[test]
    fn a_movie_is_addressed_by_its_number() {
        let movie = FilmTarget::new(FilmRef::movie(693_134), None).unwrap();
        assert!(
            embed_url(BASE, movie)
                .starts_with("https://embed.beamcube.top/embed/movie/693134?autoplay=1&sub=off")
        );
        assert!(availability_url(BASE, movie).ends_with("/embed/movie/693134.json"));
        assert!(subtitles_url(BASE, "tt1", movie).ends_with("/api/subs?id=tt1"));
    }

    #[test]
    fn an_episode_also_names_its_season() {
        assert!(availability_url(BASE, episode()).ends_with("/embed/tv/1396/2/5.json"));
        assert!(subtitles_url(BASE, "tt1", episode()).ends_with("?id=tt1&s=2&e=5"));
    }
}
