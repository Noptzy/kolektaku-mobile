#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NetworkStateDto {
    pub offline_mode: bool,
    pub looks_down: bool,
}
