#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct PrepareSummaryDto {
    pub home_parts: u32,
    pub details: u32,
    pub units: u32,
    pub stopped_early: bool,
}
