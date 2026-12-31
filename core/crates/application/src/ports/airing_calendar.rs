use domain::error::SourceError;
use domain::schedule::{AirSpan, ScheduledTitle};

use super::BoxFuture;

pub trait AiringCalendar: Send + Sync {
    fn airings(&self, span: AirSpan) -> BoxFuture<'_, Result<Vec<ScheduledTitle>, SourceError>>;
}
