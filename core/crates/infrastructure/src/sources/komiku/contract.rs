use crate::fixtures;
use crate::sources::contract::ContractSite;

pub fn site() -> ContractSite {
    ContractSite {
        route,
        search_query: "chainsaw",
        item_id: "chainsaw-man",
        min_units: 232,
    }
}

pub fn route(url: &str) -> Option<String> {
    let path = url.split_once("/api/")?.1;
    let name = if path.starts_with("search?") {
        "search.json"
    } else if path.starts_with("comics?") {
        "listing.json"
    } else if path == "comics/chainsaw-man" {
        "detail.json"
    } else if path == "comics/chainsaw-man/chapters" {
        "chapters.json"
    } else if path.starts_with("comics/chainsaw-man/chapters/") {
        "pages.json"
    } else {
        return None;
    };
    Some(fixtures::komiku(name))
}
