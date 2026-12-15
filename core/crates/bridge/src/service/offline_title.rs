use std::time::Duration;

use application::detail::MediaView;
use application::ports::{DetailSnapshots, MetadataCatalog};
use domain::download::DownloadTarget;
use infrastructure::http::HttpRequest;
use infrastructure::storage::OfflineTitle;

use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::offline::OfflineTitleDto;
use crate::state::AppState;

const SHORT_SYNOPSIS_CHARS: usize = 400;
const COVER_WAIT: Duration = Duration::from_secs(5);

fn short(text: &str) -> Option<String> {
    let plain = text.split_whitespace().collect::<Vec<_>>().join(" ");
    if plain.is_empty() {
        return None;
    }
    let mut cut: String = plain.chars().take(SHORT_SYNOPSIS_CHARS).collect();
    if cut.len() < plain.len() {
        cut.push('…');
    }
    Some(cut)
}

pub fn info_from(view: Option<&MediaView>, title: &str) -> OfflineTitle {
    let (synopsis, episodes) = match view {
        Some(MediaView::Catalog(view)) => (
            short(&view.detail.description),
            view.detail.summary.unit_count,
        ),
        Some(MediaView::Site(view)) => (short(&view.detail.synopsis), view.detail.unit_count),
        None => (None, None),
    };
    OfflineTitle {
        title: title.to_string(),
        synopsis,
        episodes,
    }
}

pub async fn remember_title<C: MetadataCatalog>(state: &AppState<C>, target: &DownloadTarget) {
    let stored = state
        .detail_snapshots
        .read_view(target.kind, &target.media)
        .await
        .ok()
        .flatten();
    let info = info_from(stored.as_ref().map(|stored| &stored.view), &target.title);
    let cover = match &target.cover_url {
        Some(url) => {
            let fetch = state.downloader.bytes.fetch(HttpRequest::get(url));
            tokio::time::timeout(COVER_WAIT, fetch)
                .await
                .ok()
                .and_then(Result::ok)
        }
        None => None,
    };
    let _ = state
        .offline_items
        .save_title(target.kind, &target.media, info, cover)
        .await;
}

pub async fn stored_title<C: MetadataCatalog>(
    state: &AppState<C>,
    kind: MediaKindDto,
    reference: &MediaRefDto,
) -> Option<OfflineTitleDto> {
    let media = reference.to_domain()?;
    let (info, cover) = state
        .offline_items
        .title(kind.into(), &media)
        .await
        .ok()??;
    Some(OfflineTitleDto::new(info, cover))
}
