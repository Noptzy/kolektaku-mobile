use domain::error::SourceError;
use serde::de::DeserializeOwned;

use crate::config::CatalogService;
use crate::http::HttpResponse;

pub fn missing_key(service: CatalogService) -> SourceError {
    SourceError::Unsupported(format!("kunci {} belum diisi", service.name()))
}

pub fn switched_off(service: CatalogService) -> SourceError {
    SourceError::Unsupported(format!("{} sedang dimatikan", service.name()))
}

pub fn read_answer<T: DeserializeOwned>(
    service: CatalogService,
    response: &HttpResponse,
) -> Result<T, SourceError> {
    let name = service.name();
    match response.status {
        200..=299 => serde_json::from_str(&response.body).map_err(|error| {
            SourceError::MarkupChanged(format!("jawaban {name} tidak dikenali: {error}"))
        }),
        401 | 403 => Err(SourceError::Unsupported(format!("{name} menolak kunci"))),
        404 => Err(SourceError::NotFound(format!("tidak ada di {name}"))),
        429 => Err(SourceError::RateLimited {
            retry_after_secs: response.header_number("retry-after"),
        }),
        status => Err(SourceError::Unavailable(format!(
            "{name} menjawab {status}"
        ))),
    }
}

#[cfg(test)]
mod tests {
    use serde_json::Value;

    use super::*;

    fn read(status: u16, body: &str) -> Result<Value, SourceError> {
        read_answer(CatalogService::Tmdb, &HttpResponse::new(status, body))
    }

    #[test]
    fn a_good_answer_is_parsed() {
        assert_eq!(read(200, "[1]").unwrap()[0], 1);
    }

    #[test]
    fn each_failure_keeps_its_meaning() {
        assert!(matches!(read(200, "{"), Err(SourceError::MarkupChanged(_))));
        assert!(matches!(read(401, "{}"), Err(SourceError::Unsupported(_))));
        assert!(matches!(read(403, "{}"), Err(SourceError::Unsupported(_))));
        assert!(matches!(read(404, "{}"), Err(SourceError::NotFound(_))));
        assert!(matches!(read(503, "x"), Err(SourceError::Unavailable(_))));
        assert!(matches!(read(400, "x"), Err(SourceError::Unavailable(_))));
    }

    #[test]
    fn a_rate_limit_says_how_long_to_wait() {
        let response = HttpResponse::new(429, "").with_header("retry-after", "7");
        let answer: Result<Value, _> = read_answer(CatalogService::Mal, &response);
        assert_eq!(
            answer,
            Err(SourceError::RateLimited {
                retry_after_secs: Some(7)
            })
        );
    }

    #[test]
    fn a_missing_key_and_a_switched_off_service_name_the_service() {
        let missing = missing_key(CatalogService::Tmdb);
        assert_eq!(
            missing,
            SourceError::Unsupported("kunci TMDB belum diisi".into())
        );
        let off = switched_off(CatalogService::Mal);
        assert_eq!(
            off,
            SourceError::Unsupported("MyAnimeList sedang dimatikan".into())
        );
    }
}
