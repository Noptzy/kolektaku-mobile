use std::sync::Arc;

use application::ports::BoxFuture;
use domain::error::SourceError;

use super::{HttpClient, HttpRequest, HttpResponse, Lane, RateLimitedClient};

pub struct LanedClient {
    inner: Arc<RateLimitedClient>,
    lane: Lane,
}

impl LanedClient {
    pub fn new(inner: Arc<RateLimitedClient>, lane: Lane) -> Self {
        Self { inner, lane }
    }
}

impl HttpClient for LanedClient {
    fn send(&self, request: HttpRequest) -> BoxFuture<'_, Result<HttpResponse, SourceError>> {
        Box::pin(self.inner.send_in(request, self.lane))
    }
}
