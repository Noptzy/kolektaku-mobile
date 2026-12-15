use application::ports::MetadataCatalog;
use infrastructure::logos::find_logo;

use crate::state::AppState;

pub async fn source_logo<C: MetadataCatalog>(state: &AppState<C>, id: &str) -> Option<String> {
    let site = state.source_sites.iter().find(|site| site.id == id)?;
    if let Some(logo) = &site.logo {
        return Some(logo.clone());
    }
    let key = format!("logo:{id}");
    find_logo(state.http.as_ref(), &state.logo_cache, &key, &site.base_url).await
}
