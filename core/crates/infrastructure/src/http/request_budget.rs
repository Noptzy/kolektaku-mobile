use std::sync::{Arc, Mutex};

use super::Pause;

const MILLIS_PER_MINUTE: f64 = 60_000.0;
const YIELD_RECHECK_MILLIS: u64 = 250;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Lane {
    Screen,
    Aside,
    Background,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct BudgetSettings {
    pub per_minute: f64,
    pub burst: f64,
    pub screen_reserve: f64,
    pub server_floor: f64,
    pub background_per_minute: f64,
    pub background_burst: f64,
}

impl Default for BudgetSettings {
    fn default() -> Self {
        Self {
            per_minute: 20.0,
            burst: 8.0,
            screen_reserve: 3.0,
            server_floor: 2.0,
            background_per_minute: 8.0,
            background_burst: 5.0,
        }
    }
}

struct Bucket {
    tokens: f64,
    background_tokens: f64,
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
            background_tokens: settings.background_burst,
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
        self.take_cost(lane, 1).await;
    }

    pub async fn take_cost(&self, lane: Lane, cost: u32) {
        let _waiting = (lane == Lane::Screen).then(|| WaitingScreen::enter(self));
        loop {
            match self.try_take(lane, f64::from(cost.max(1))) {
                Turn::Go => return,
                Turn::Wait(millis) => {
                    self.pause.sleep(millis).await;
                    tokio::task::yield_now().await;
                }
            }
        }
    }

    pub fn sync_with_server(&self, remaining: u64) {
        let now = self.pause.now_millis();
        let mut bucket = self.bucket.lock().unwrap();
        self.refill(&mut bucket, now);
        let allowed = remaining as f64 - self.settings.server_floor;
        bucket.tokens = bucket.tokens.min(allowed);
    }

    fn refill(&self, bucket: &mut Bucket, now: u64) {
        let elapsed = now.saturating_sub(bucket.updated_at) as f64;
        let refilled = bucket.tokens + elapsed * self.settings.per_minute / MILLIS_PER_MINUTE;
        bucket.tokens = refilled.min(self.settings.burst);
        let background = bucket.background_tokens
            + elapsed * self.settings.background_per_minute / MILLIS_PER_MINUTE;
        bucket.background_tokens = background.min(self.settings.background_burst);
        bucket.updated_at = now;
    }

    fn try_take(&self, lane: Lane, cost: f64) -> Turn {
        let now = self.pause.now_millis();
        let mut bucket = self.bucket.lock().unwrap();
        self.refill(&mut bucket, now);
        if lane != Lane::Screen && bucket.screens_waiting > 0 {
            return Turn::Wait(YIELD_RECHECK_MILLIS);
        }
        let affordable = cost.min(self.settings.burst);
        let needed = match lane {
            Lane::Screen => affordable,
            Lane::Aside | Lane::Background => {
                (affordable + self.settings.screen_reserve).min(self.settings.burst)
            }
        };
        if lane == Lane::Background {
            let share = cost.min(self.settings.background_burst);
            if bucket.background_tokens < share {
                let missing = share - bucket.background_tokens;
                let millis = missing * MILLIS_PER_MINUTE / self.settings.background_per_minute;
                return Turn::Wait(millis.ceil() as u64);
            }
        }
        if bucket.tokens >= needed {
            bucket.tokens -= cost;
            if lane == Lane::Background {
                bucket.background_tokens -= cost;
            }
            return Turn::Go;
        }
        let missing = needed - bucket.tokens;
        let millis = missing * MILLIS_PER_MINUTE / self.settings.per_minute;
        Turn::Wait(millis.ceil() as u64)
    }
}
