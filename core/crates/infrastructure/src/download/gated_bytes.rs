use std::path::PathBuf;
use std::sync::Arc;

use application::downloads::CancelToken;
use application::ports::BoxFuture;
use domain::error::SourceError;

use super::bytes::{ByteFetcher, ByteProgress};
use crate::http::{HttpRequest, NetworkGate, offline_error};

pub struct GatedBytes {
    inner: Arc<dyn ByteFetcher>,
    gate: Arc<NetworkGate>,
}

impl GatedBytes {
    pub fn new(inner: Arc<dyn ByteFetcher>, gate: Arc<NetworkGate>) -> Self {
        Self { inner, gate }
    }
}

impl ByteFetcher for GatedBytes {
    fn fetch(&self, request: HttpRequest) -> BoxFuture<'_, Result<Vec<u8>, SourceError>> {
        if self.gate.is_offline() {
            return Box::pin(async { Err(offline_error()) });
        }
        self.inner.fetch(request)
    }

    fn save(
        &self,
        request: HttpRequest,
        path: PathBuf,
        cancel: CancelToken,
        progress: ByteProgress,
    ) -> BoxFuture<'_, Result<u64, SourceError>> {
        if self.gate.is_offline() {
            return Box::pin(async { Err(offline_error()) });
        }
        self.inner.save(request, path, cancel, progress)
    }
}

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use application::testing::FakeClock;

    use super::GatedBytes;
    use crate::download::bytes::ByteFetcher;
    use crate::download::fake_bytes::FakeBytes;
    use crate::http::{HttpRequest, NetworkGate};

    #[tokio::test]
    async fn file_fetches_wait_for_offline_mode_to_end() {
        let gate = Arc::new(NetworkGate::new(Arc::new(FakeClock::at(1))));
        let inner = FakeBytes::default().with("https://c.test/a.jpg", Ok(vec![7]));
        let bytes = GatedBytes::new(Arc::new(inner), gate.clone());
        gate.set_offline(true);
        assert!(
            bytes
                .fetch(HttpRequest::get("https://c.test/a.jpg"))
                .await
                .is_err()
        );
        gate.set_offline(false);
        let fetched = bytes.fetch(HttpRequest::get("https://c.test/a.jpg")).await;
        assert_eq!(fetched.unwrap(), vec![7]);
    }
}
