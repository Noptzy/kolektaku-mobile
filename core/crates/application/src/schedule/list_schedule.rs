use std::sync::Arc;

use domain::error::SourceError;
use domain::schedule::{AirSpan, ScheduledTitle};

use crate::ports::AiringCalendar;

type Answer = Result<Vec<ScheduledTitle>, SourceError>;

pub struct ListSchedule {
    calendars: Vec<Arc<dyn AiringCalendar>>,
}

impl ListSchedule {
    pub fn new(calendars: Vec<Arc<dyn AiringCalendar>>) -> Self {
        Self { calendars }
    }

    pub async fn execute(&self, span: AirSpan) -> Answer {
        let asked: Vec<_> = self
            .calendars
            .iter()
            .cloned()
            .map(|calendar| tokio::spawn(async move { calendar.airings(span).await }))
            .collect();
        let mut found = Vec::new();
        let mut answered = false;
        let mut first_error = None;
        for pending in asked {
            match pending.await {
                Ok(Ok(titles)) => {
                    answered = true;
                    found.extend(titles);
                }
                Ok(Err(error)) => first_error = first_error.or(Some(error)),
                Err(_) => {}
            }
        }
        match first_error {
            Some(error) if !answered => Err(error),
            _ => Ok(in_order(found)),
        }
    }
}

fn in_order(mut found: Vec<ScheduledTitle>) -> Vec<ScheduledTitle> {
    found.sort_by_key(|title| title.at_secs);
    let mut kept: Vec<ScheduledTitle> = Vec::with_capacity(found.len());
    for title in found {
        let twin = kept
            .iter_mut()
            .rev()
            .take_while(|known| known.at_secs == title.at_secs)
            .find(|known| known.is_same_moment(&title));
        match twin {
            Some(known) => known.join(title),
            None => kept.push(title),
        }
    }
    kept
}
