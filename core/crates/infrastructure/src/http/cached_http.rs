use std::sync::Arc;

use application::ports::BoxFuture;
use domain::error::SourceError;

use super::{HttpClient, HttpRequest, HttpResponse, ResponseCache};

pub type TtlPolicy = fn(&HttpRequest) -> Option<u64>;

pub struct CachedHttp {
    inner: Arc<dyn HttpClient>,
    cache: Arc<ResponseCache>,
    ttl_of: TtlPolicy,
}

impl CachedHttp {
    pub fn new(inner: Arc<dyn HttpClient>, cache: Arc<ResponseCache>, ttl_of: TtlPolicy) -> Self {
        Self {
            inner,
            cache,
            ttl_of,
        }
    }
}

fn key_of(request: &HttpRequest) -> String {
    format!(
        "{:?} {}\n{}",
        request.method,
        request.url,
        request.body.as_deref().unwrap_or_default()
    )
}

fn storable(response: &HttpResponse) -> bool {
    response.status == 200 && !response.body.contains("\"errors\"")
}

fn origin_is_struggling(response: &HttpResponse) -> bool {
    response.status == 429 || response.status >= 500
}

impl HttpClient for CachedHttp {
    fn send(&self, request: HttpRequest) -> BoxFuture<'_, Result<HttpResponse, SourceError>> {
        Box::pin(async move {
            let Some(ttl) = (self.ttl_of)(&request) else {
                return self.inner.send(request).await;
            };
            let key = key_of(&request);
            let cached = self.cache.lookup(&key).await;
            if let Some(hit) = cached.as_ref().filter(|hit| hit.age_secs < ttl) {
                return Ok(HttpResponse::new(200, hit.body.clone()));
            }
            match self.inner.send(request).await {
                Ok(response) if origin_is_struggling(&response) => match cached {
                    Some(stale) => Ok(HttpResponse::new(200, stale.body)),
                    None => Ok(response),
                },
                Ok(response) => {
                    if storable(&response) {
                        self.cache.store(&key, &response.body).await;
                    }
                    Ok(response)
                }
                Err(error) => match cached {
                    Some(stale) => Ok(HttpResponse::new(200, stale.body)),
                    None => Err(error),
                },
            }
        })
    }
}
