use domain::error::SourceError;

use super::mapping::{MappedKind, TitleMapping};
use crate::catalog::tmdb::{TmdbClient, TmdbFound, TmdbRef};

fn only(ids: &[u64]) -> Option<u64> {
    match ids {
        [id] => Some(*id),
        _ => None,
    }
}

fn certain(kind: MappedKind, found: &TmdbFound) -> Option<TmdbRef> {
    let show = only(&found.shows).map(TmdbRef::Show);
    let movie = only(&found.movies).map(TmdbRef::Movie);
    match kind {
        MappedKind::Show => show,
        MappedKind::Movie => movie,
        MappedKind::Extra => show.xor(movie),
    }
}

pub async fn resolve_tmdb(
    client: &TmdbClient,
    mapping: &TitleMapping,
) -> Result<Option<TmdbRef>, SourceError> {
    match (mapping.kind, mapping.tmdb) {
        (MappedKind::Show, Some(id)) => return Ok(Some(TmdbRef::Show(id))),
        (MappedKind::Movie, Some(id)) => return Ok(Some(TmdbRef::Movie(id))),
        _ => {}
    }
    if let Some(tvdb) = mapping.tvdb.filter(|_| mapping.kind != MappedKind::Movie) {
        let found = client.find_by_tvdb(tvdb).await?;
        if let Some(show) = only(&found.shows) {
            return Ok(Some(TmdbRef::Show(show)));
        }
    }
    let Some(imdb) = &mapping.imdb else {
        return Ok(None);
    };
    Ok(certain(mapping.kind, &client.find_by_imdb(imdb).await?))
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use super::*;
    use crate::catalog::tmdb::DEFAULTS;
    use crate::config::{CatalogKeys, CatalogService};
    use crate::http::{FakeHttp, HttpResponse};

    const NOTHING: &str = r#"{"movie_results":[],"tv_results":[]}"#;

    fn mapping(kind: MappedKind) -> TitleMapping {
        TitleMapping {
            kind,
            mal: None,
            tmdb: None,
            tvdb: None,
            imdb: None,
            airings: Vec::new(),
        }
    }

    async fn resolve(
        mapping: &TitleMapping,
        tvdb: &'static str,
        imdb: &'static str,
    ) -> (Option<TmdbRef>, usize) {
        let http = Arc::new(FakeHttp::replying(move |request| {
            let by_tvdb = request.url.contains("tvdb_id");
            Ok(HttpResponse::new(200, if by_tvdb { tvdb } else { imdb }))
        }));
        let keys = Arc::new(CatalogKeys::default());
        keys.set(CatalogService::Tmdb, Some("uji"));
        let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
        let found = resolve_tmdb(&client, mapping).await.unwrap();
        (found, http.requests().len())
    }

    #[tokio::test]
    async fn a_known_id_needs_no_lookup() {
        let mut show = mapping(MappedKind::Show);
        show.tmdb = Some(209_867);
        let found = resolve(&show, NOTHING, NOTHING).await;
        assert_eq!(found, (Some(TmdbRef::Show(209_867)), 0));
        let mut movie = mapping(MappedKind::Movie);
        movie.tmdb = Some(372_058);
        let found = resolve(&movie, NOTHING, NOTHING).await;
        assert_eq!(found, (Some(TmdbRef::Movie(372_058)), 0));
    }

    #[tokio::test]
    async fn a_later_season_is_found_through_its_shared_show_id() {
        let mut second = mapping(MappedKind::Show);
        second.tvdb = Some(424_536);
        let hit = r#"{"movie_results":[],"tv_results":[{"id":209867}]}"#;
        let found = resolve(&second, hit, NOTHING).await;
        assert_eq!(found, (Some(TmdbRef::Show(209_867)), 1));
    }

    #[tokio::test]
    async fn an_extra_never_trusts_an_id_of_unknown_type() {
        let mut extra = mapping(MappedKind::Extra);
        extra.tmdb = Some(5);
        assert_eq!(resolve(&extra, NOTHING, NOTHING).await, (None, 0));
        extra.imdb = Some("tt1".into());
        let movie = r#"{"movie_results":[{"id":9}],"tv_results":[]}"#;
        let found = resolve(&extra, NOTHING, movie).await;
        assert_eq!(found.0, Some(TmdbRef::Movie(9)));
    }

    #[tokio::test]
    async fn an_ambiguous_or_empty_lookup_links_nothing() {
        let mut show = mapping(MappedKind::Show);
        show.tvdb = Some(1);
        show.imdb = Some("tt1".into());
        let twins = r#"{"movie_results":[],"tv_results":[{"id":1},{"id":2}]}"#;
        assert_eq!(resolve(&show, twins, twins).await, (None, 2));
        assert_eq!(resolve(&show, NOTHING, NOTHING).await, (None, 2));
    }
}
