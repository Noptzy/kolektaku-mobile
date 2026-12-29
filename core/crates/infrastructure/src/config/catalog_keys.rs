use std::sync::RwLock;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum CatalogService {
    Tmdb,
    Mal,
}

impl CatalogService {
    pub fn name(self) -> &'static str {
        match self {
            Self::Tmdb => "TMDB",
            Self::Mal => "MyAnimeList",
        }
    }
}

#[derive(Default)]
pub struct CatalogKeys {
    tmdb: RwLock<Option<String>>,
    mal: RwLock<Option<String>>,
}

impl CatalogKeys {
    fn slot(&self, service: CatalogService) -> &RwLock<Option<String>> {
        match service {
            CatalogService::Tmdb => &self.tmdb,
            CatalogService::Mal => &self.mal,
        }
    }

    pub fn get(&self, service: CatalogService) -> Option<String> {
        self.slot(service).read().unwrap().clone()
    }

    pub fn is_set(&self, service: CatalogService) -> bool {
        self.slot(service).read().unwrap().is_some()
    }

    pub fn set(&self, service: CatalogService, key: Option<&str>) {
        *self.slot(service).write().unwrap() = key.and_then(usable_key);
    }
}

pub fn usable_key(raw: &str) -> Option<String> {
    let key = raw.trim();
    let printable = key.chars().all(|letter| letter.is_ascii_graphic());
    (!key.is_empty() && printable).then(|| key.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_key_is_kept_per_service_and_can_be_taken_back() {
        let keys = CatalogKeys::default();
        assert!(!keys.is_set(CatalogService::Tmdb));
        keys.set(CatalogService::Tmdb, Some(" uji "));
        assert_eq!(keys.get(CatalogService::Tmdb).as_deref(), Some("uji"));
        assert_eq!(keys.get(CatalogService::Mal), None);
        keys.set(CatalogService::Tmdb, None);
        assert!(!keys.is_set(CatalogService::Tmdb));
    }

    #[test]
    fn blank_or_broken_keys_count_as_no_key() {
        for raw in ["", "   ", "dua kata", "baris\nbaru", "kunci–miring"] {
            assert_eq!(usable_key(raw), None, "{raw:?}");
        }
        assert_eq!(usable_key("abc.DEF-1_2").as_deref(), Some("abc.DEF-1_2"));
    }

    #[test]
    fn every_service_has_its_own_name() {
        assert_eq!(CatalogService::Tmdb.name(), "TMDB");
        assert_eq!(CatalogService::Mal.name(), "MyAnimeList");
    }
}
