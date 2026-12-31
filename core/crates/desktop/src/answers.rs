use axum::Json;
use axum::http::StatusCode;
use axum::response::{IntoResponse, Response};
use bridge::error::{BridgeError, BridgeErrorKind};
use serde_json::json;

pub struct Problem(pub BridgeError);

impl From<BridgeError> for Problem {
    fn from(error: BridgeError) -> Self {
        Self(error)
    }
}

fn wording(kind: BridgeErrorKind) -> (StatusCode, &'static str) {
    match kind {
        BridgeErrorKind::NotFound => (StatusCode::NOT_FOUND, "Judul ini tidak ditemukan."),
        BridgeErrorKind::RateLimited | BridgeErrorKind::QuotaExceeded => (
            StatusCode::TOO_MANY_REQUESTS,
            "Terlalu banyak permintaan. Coba lagi sebentar lagi.",
        ),
        BridgeErrorKind::Network => (
            StatusCode::BAD_GATEWAY,
            "Tidak bisa tersambung. Periksa internetmu.",
        ),
        _ => (
            StatusCode::BAD_GATEWAY,
            "Sumbernya sedang bermasalah. Coba lagi sebentar lagi.",
        ),
    }
}

impl IntoResponse for Problem {
    fn into_response(self) -> Response {
        let (status, message) = wording(self.0.kind);
        (status, Json(json!({ "message": message }))).into_response()
    }
}

pub fn bad_request() -> Response {
    let body = json!({ "message": "Permintaannya tidak lengkap." });
    (StatusCode::BAD_REQUEST, Json(body)).into_response()
}
