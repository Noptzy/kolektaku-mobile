use std::sync::{Arc, Mutex};

use super::Pause;

const MILLIS_PER_MINUTE: f64 = 60_000.0;
const BACKGROUND_RECHECK_MILLIS: u64 = 250;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Lane {
    Screen,
    Background,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BudgetSettings {
    pub per_minute: f64,
    pub burst: f64,
    pub screen_reserve: f64,
}

impl Default for BudgetSettings {
    fn default() -> Self {
        Self {
            per_minute: 25.0,
            burst: 10.0,
            screen_reserve: 3.0,
        }
    }
}

struct Bucket {
    tokens: f64,
    updated_at: u64,
    screens_waiting: usize,
}

enum Turn {
    Go,
    Wait(u64),
}

pub struct RequestBudget {
    pause: Arc<dyn Pause>,
    settings: BudgetSettings,
    bucket: Mutex<Bucket>,
}

struct WaitingScreen<'a>(&'a RequestBudget);

impl<'a> WaitingScreen<'a> {
    fn enter(budget: &'a RequestBudget) -> Self {
        budget.bucket.lock().unwrap().screens_waiting += 1;
        Self(budget)
    }
}

impl Drop for WaitingScreen<'_> {
    fn drop(&mut self) {
        self.0.bucket.lock().unwrap().screens_waiting -= 1;
    }
}

impl RequestBudget {
    pub fn new(pause: Arc<dyn Pause>, settings: BudgetSettings) -> Self {
        let bucket = Bucket {
            tokens: settings.burst,
            updated_at: pause.now_millis(),
            screens_waiting: 0,
        };
        Self {
            pause,
            settings,
            bucket: Mutex::new(bucket),
        }
    }

    pub async fn take(&self, lane: Lane) {
        let _waiting = (lane == Lane::Screen).then(|| WaitingScreen::enter(self));
        loop {
            match self.try_take(lane) {
                Turn::Go => return,
                Turn::Wait(millis) => {
                    self.pause.sleep(millis).await;
                    tokio::task::yield_now().await;
                }
            }
        }
    }

    fn try_take(&self, lane: Lane) -> Turn {
        let now = self.pause.now_millis();
        let mut bucket = self.bucket.lock().unwrap();
        let elapsed = now.saturating_sub(bucket.updated_at) as f64;
        let refilled = bucket.tokens + elapsed * self.settings.per_minute / MILLIS_PER_MINUTE;
        bucket.tokens = refilled.min(self.settings.burst);
        bucket.updated_at = now;
        if lane == Lane::Background && bucket.screens_waiting > 0 {
            return Turn::Wait(BACKGROUND_RECHECK_MILLIS);
        }
        let needed = match lane {
            Lane::Screen => 1.0,
            Lane::Background => 1.0 + self.settings.screen_reserve,
        };
        if bucket.tokens >= needed {
            bucket.tokens -= 1.0;
            return Turn::Go;
        }
        let missing = needed - bucket.tokens;
        let millis = missing * MILLIS_PER_MINUTE / self.settings.per_minute;
        Turn::Wait(millis.ceil() as u64)
    }
}
