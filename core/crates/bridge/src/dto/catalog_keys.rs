use infrastructure::catalog::access::KeyVerdict;
use infrastructure::config::CatalogService;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CatalogServiceDto {
    Tmdb,
    Mal,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum KeyVerdictDto {
    Accepted,
    Rejected,
    Unchecked,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct CatalogKeysDto {
    pub tmdb: bool,
    pub mal: bool,
}

impl From<CatalogServiceDto> for CatalogService {
    fn from(service: CatalogServiceDto) -> Self {
        match service {
            CatalogServiceDto::Tmdb => Self::Tmdb,
            CatalogServiceDto::Mal => Self::Mal,
        }
    }
}

impl From<KeyVerdict> for KeyVerdictDto {
    fn from(verdict: KeyVerdict) -> Self {
        match verdict {
            KeyVerdict::Accepted => Self::Accepted,
            KeyVerdict::Rejected => Self::Rejected,
            KeyVerdict::Unchecked => Self::Unchecked,
        }
    }
}
