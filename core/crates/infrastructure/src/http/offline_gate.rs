use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};

use application::ports::{BoxFuture, Clock};
use domain::error::SourceError;

use super::{HttpClient, HttpRequest, HttpResponse};

pub const OFFLINE_MODE: &str = "offline mode is on";
const FAILURES_FOR_DOWN: u32 = 3;
const DOWN_WINDOW_SECS: u64 = 60;

pub struct NetworkGate {
    offline: AtomicBool,
    failures: AtomicU32,
    last_failure_secs: AtomicU64,
    clock: Arc<dyn Clock>,
}

impl NetworkGate {
    pub fn new(clock: Arc<dyn Clock>) -> Self {
        Self {
            offline: AtomicBool::new(false),
            failures: AtomicU32::new(0),
            last_failure_secs: AtomicU64::new(0),
            clock,
        }
    }

    pub fn set_offline(&self, offline: bool) {
        self.offline.store(offline, Ordering::SeqCst);
    }

    pub fn is_offline(&self) -> bool {
        self.offline.load(Ordering::SeqCst)
    }

    pub fn looks_down(&self) -> bool {
        let recent = self
            .clock
            .now_secs()
            .saturating_sub(self.last_failure_secs.load(Ordering::SeqCst))
            <= DOWN_WINDOW_SECS;
        recent && self.failures.load(Ordering::SeqCst) >= FAILURES_FOR_DOWN
    }

    pub fn record<T>(&self, outcome: &Result<T, SourceError>) {
        match outcome {
            Err(SourceError::Network(_)) => {
                self.failures.fetch_add(1, Ordering::SeqCst);
                self.last_failure_secs
                    .store(self.clock.now_secs(), Ordering::SeqCst);
            }
            _ => self.failures.store(0, Ordering::SeqCst),
        }
    }
}

pub fn offline_error() -> SourceError {
    SourceError::Network(OFFLINE_MODE.to_string())
}

pub struct GatedClient {
    inner: Arc<dyn HttpClient>,
    gate: Arc<NetworkGate>,
}

impl GatedClient {
    pub fn new(inner: Arc<dyn HttpClient>, gate: Arc<NetworkGate>) -> Self {
        Self { inner, gate }
    }
}

impl HttpClient for GatedClient {
    fn send(&self, request: HttpRequest) -> BoxFuture<'_, Result<HttpResponse, SourceError>> {
        Box::pin(async move {
            if self.gate.is_offline() {
                return Err(offline_error());
            }
            let outcome = self.inner.send(request).await;
            self.gate.record(&outcome);
            outcome
        })
    }
}

#[cfg(test)]
mod tests;
