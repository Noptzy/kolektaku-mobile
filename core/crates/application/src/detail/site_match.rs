use domain::media::{MediaId, MediaKind};
use domain::source::{SourceDetail, SourceId};

use crate::catalog::known_title_of;
use crate::ports::MetadataCatalog;

pub async fn catalog_match<C: MetadataCatalog>(
    catalog: &C,
    kind: MediaKind,
    source: &SourceId,
    detail: &SourceDetail,
) -> Option<MediaId> {
    let told = detail.catalog_id.and_then(MediaId::new);
    if told.is_some() {
        return told;
    }
    known_title_of(catalog, kind, source, &detail.item).await
}
