use crate::http::{HttpClient, HttpRequest, ResponseCache};

use super::icon_links::{best_icon, favicon_of, manifest_icons, page_icons};

pub const LOGO_KEEP_SECS: u64 = 30 * 24 * 60 * 60;

async fn page_body(http: &dyn HttpClient, url: &str) -> Option<(String, String)> {
    let response = http.send(HttpRequest::get(url)).await.ok()?;
    response
        .is_success()
        .then_some((response.body, response.url))
}

async fn discover(http: &dyn HttpClient, page_url: &str) -> Option<Option<String>> {
    let (html, final_url) = page_body(http, page_url).await?;
    let landing = if final_url.is_empty() {
        page_url.to_string()
    } else {
        final_url
    };
    let found = page_icons(&html, &landing);
    let mut candidates = found.icons;
    if let Some(manifest) = found.manifest
        && let Some((json, _)) = page_body(http, &manifest).await
    {
        candidates.extend(manifest_icons(&json, &manifest));
    }
    let best = best_icon(&candidates).map(|icon| icon.url.clone());
    Some(best.or_else(|| favicon_of(&landing)))
}

pub async fn find_logo(
    http: &dyn HttpClient,
    cache: &ResponseCache,
    key: &str,
    page_url: &str,
) -> Option<String> {
    if let Some(hit) = cache
        .lookup(key)
        .await
        .filter(|hit| hit.age_secs < LOGO_KEEP_SECS)
    {
        return (!hit.body.is_empty()).then_some(hit.body);
    }
    let found = discover(http, page_url).await?;
    cache.store(key, found.as_deref().unwrap_or_default()).await;
    found
}

#[cfg(test)]
mod tests;
