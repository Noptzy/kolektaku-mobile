use domain::film::{CrewMember, FilmFirm};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CrewMemberDto {
    pub id: u64,
    pub name: String,
    pub jobs: Vec<String>,
    pub photo_url: Option<String>,
}

impl From<&CrewMember> for CrewMemberDto {
    fn from(member: &CrewMember) -> Self {
        Self {
            id: member.id,
            name: member.name.clone(),
            jobs: member.jobs.clone(),
            photo_url: member.photo_url.clone(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmFirmDto {
    pub id: u64,
    pub name: String,
    pub logo_url: Option<String>,
    pub is_network: bool,
}

impl From<&FilmFirm> for FilmFirmDto {
    fn from(firm: &FilmFirm) -> Self {
        Self {
            id: firm.id,
            name: firm.name.clone(),
            logo_url: firm.logo_url.clone(),
            is_network: firm.is_network,
        }
    }
}
