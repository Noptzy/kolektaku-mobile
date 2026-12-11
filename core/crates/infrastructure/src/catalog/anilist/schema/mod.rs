mod cover;
mod credits;
mod detail;
mod lenient;
pub use lenient::lenient;
mod page;
mod people;
mod profile;
mod summary;

pub use cover::RawCoverPage;
pub use credits::{RawCharacterEdge, RawEdges, RawRecommendations, RawRelationEdge, RawStaffEdge};
pub use detail::{RawDetail, RawExternalLink, RawStreamingEpisode, RawTrailer};
pub use page::{RawBatchPage, RawDetailResponse, RawListResponse, RawPage};
pub use people::{
    RawPeoplePage, RawPeopleResponse, RawPerson, RawPersonName, RawStudio, RawStudioResponse,
};
pub use profile::{RawAppearanceEdge, RawProfile, RawProfileResponse};
pub use summary::{RawDate, RawKind, RawSummary};
