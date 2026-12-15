mod cached_http;
mod client;
mod doh;
mod doh_answer;
mod laned_client;
mod offline_gate;
mod pause;
mod rate_limit;
mod request;
mod request_budget;
mod reqwest_client;
mod response;
mod response_cache;

#[cfg(test)]
mod cached_http_tests;
#[cfg(test)]
mod fake_http;
#[cfg(test)]
mod fake_pause;
#[cfg(test)]
mod local_server;
#[cfg(test)]
mod rate_limit_tests;
#[cfg(test)]
mod request_budget_tests;
#[cfg(test)]
mod reqwest_client_tests;

pub use cached_http::{CachedHttp, TtlPolicy};
pub use client::HttpClient;
pub use doh::{DohDns, DohResolver};
pub use doh_answer::DOH_ENDPOINT;
pub use laned_client::LanedClient;
pub use offline_gate::{GatedClient, NetworkGate, OFFLINE_MODE, offline_error};
pub use pause::{Pause, SystemPause};
pub use rate_limit::{CostPolicy, RateLimitSettings, RateLimitedClient};
pub use request::{HttpMethod, HttpRequest};
pub use request_budget::{BudgetSettings, Lane, RequestBudget};
pub use reqwest_client::ReqwestClient;
pub(crate) use reqwest_client::network_error;
pub use response::HttpResponse;
pub use response_cache::{CacheHit, ResponseCache};

#[cfg(test)]
pub use fake_http::FakeHttp;
#[cfg(test)]
pub use fake_pause::FakePause;
