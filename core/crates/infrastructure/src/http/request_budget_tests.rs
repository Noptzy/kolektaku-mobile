use std::future::Future;
use std::pin::Pin;
use std::sync::{Arc, Mutex};
use std::task::Poll;

use super::{
    BudgetSettings, FakeHttp, FakePause, HttpClient, HttpRequest, HttpResponse, Lane, LanedClient,
    Pause, RateLimitSettings, RateLimitedClient, RequestBudget,
};

const START: u64 = 5_000_000;
const REFILL_MILLIS: u64 = 3_000;

fn settings() -> BudgetSettings {
    BudgetSettings {
        per_minute: 20.0,
        burst: 10.0,
        screen_reserve: 3.0,
        server_floor: 2.0,
        background_per_minute: 20.0,
        background_burst: 10.0,
    }
}

fn budget() -> (Arc<RequestBudget>, Arc<FakePause>) {
    let pause = Arc::new(FakePause::at(START));
    let budget = Arc::new(RequestBudget::new(pause.clone(), settings()));
    (budget, pause)
}

#[test]
fn the_default_budget_never_allows_more_than_twenty_eight_a_minute() {
    let defaults = BudgetSettings::default();
    assert!(defaults.burst + defaults.per_minute <= 28.0);
}

async fn take_many(budget: &RequestBudget, lane: Lane, count: usize) {
    for _ in 0..count {
        budget.take(lane).await;
    }
}

#[tokio::test]
async fn a_burst_of_ten_goes_out_without_waiting() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Screen, 10).await;
    assert!(pause.sleeps().is_empty());
}

#[tokio::test]
async fn the_eleventh_request_waits_for_one_refill() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Screen, 11).await;
    assert_eq!(pause.sleeps(), vec![REFILL_MILLIS]);
}

#[tokio::test]
async fn no_minute_ever_sees_more_than_thirty_requests() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Screen, 30).await;
    assert!(pause.now_millis() - START >= 60_000);
    let waited: u64 = pause.sleeps().iter().sum();
    assert_eq!(waited, 20 * REFILL_MILLIS);
}

#[tokio::test]
async fn background_work_leaves_three_requests_for_the_screen() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Background, 7).await;
    assert!(pause.sleeps().is_empty());
    budget.take(Lane::Background).await;
    assert_eq!(pause.sleeps(), vec![REFILL_MILLIS]);
}

#[tokio::test]
async fn the_screen_may_use_the_reserve_background_work_cannot() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Background, 7).await;
    take_many(&budget, Lane::Screen, 3).await;
    assert!(pause.sleeps().is_empty());
}

#[tokio::test]
async fn a_waiting_screen_request_goes_before_waiting_background_work() {
    let (budget, _) = budget();
    take_many(&budget, Lane::Screen, 10).await;
    let finished = Mutex::new(Vec::new());
    let screen = async {
        budget.take(Lane::Screen).await;
        finished.lock().unwrap().push(Lane::Screen);
    };
    let background = async {
        budget.take(Lane::Background).await;
        finished.lock().unwrap().push(Lane::Background);
    };
    tokio::join!(background, screen);
    assert_eq!(
        *finished.lock().unwrap(),
        vec![Lane::Screen, Lane::Background]
    );
}

#[tokio::test]
async fn an_abandoned_screen_request_stops_holding_back_background_work() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Screen, 10).await;
    let mut screen: Pin<Box<dyn Future<Output = ()> + '_>> = Box::pin(budget.take(Lane::Screen));
    std::future::poll_fn(|context| {
        let _ = screen.as_mut().poll(context);
        Poll::Ready(())
    })
    .await;
    drop(screen);
    let before = pause.sleeps().len();
    budget.take(Lane::Background).await;
    let rechecks = pause.sleeps()[before..]
        .iter()
        .filter(|millis| **millis == 250)
        .count();
    assert_eq!(rechecks, 0);
}

#[tokio::test]
async fn a_laned_client_spends_from_the_shared_budget() {
    let pause = Arc::new(FakePause::at(START));
    let shared = Arc::new(RequestBudget::new(pause.clone(), settings()));
    let replies = (0..8).map(|_| Ok(HttpResponse::new(200, "{}"))).collect();
    let origin = Arc::new(FakeHttp::scripted(replies));
    let limited = Arc::new(
        RateLimitedClient::new(origin, pause.clone(), RateLimitSettings::default())
            .with_budget(shared),
    );
    let background = LanedClient::new(limited.clone(), Lane::Background);
    for index in 0..8 {
        background
            .send(HttpRequest::get(format!("https://x.test/{index}")))
            .await
            .unwrap();
    }
    assert_eq!(pause.sleeps(), vec![REFILL_MILLIS]);
}

#[tokio::test]
async fn an_expensive_request_spends_its_whole_cost() {
    let (budget, pause) = budget();
    budget.take_cost(Lane::Screen, 6).await;
    budget.take_cost(Lane::Screen, 6).await;
    assert_eq!(pause.sleeps(), vec![2 * REFILL_MILLIS]);
}

#[tokio::test]
async fn a_request_costing_more_than_the_burst_goes_once_the_bucket_is_full_and_leaves_a_debt() {
    let (budget, pause) = budget();
    budget.take_cost(Lane::Screen, 15).await;
    assert!(pause.sleeps().is_empty());
    budget.take(Lane::Screen).await;
    assert_eq!(pause.sleeps(), vec![6 * REFILL_MILLIS]);
}

#[tokio::test]
async fn an_expensive_background_request_still_gets_its_turn() {
    let (budget, pause) = budget();
    budget.take_cost(Lane::Background, 15).await;
    assert!(pause.sleeps().is_empty());
}

#[tokio::test]
async fn the_server_count_lowers_our_estimate() {
    let (budget, pause) = budget();
    budget.sync_with_server(4);
    take_many(&budget, Lane::Screen, 2).await;
    assert!(pause.sleeps().is_empty());
    budget.take(Lane::Screen).await;
    assert_eq!(pause.sleeps(), vec![REFILL_MILLIS]);
}

#[tokio::test]
async fn a_generous_server_count_never_raises_it_past_the_burst() {
    let (budget, pause) = budget();
    budget.sync_with_server(29);
    take_many(&budget, Lane::Screen, 11).await;
    assert_eq!(pause.sleeps(), vec![REFILL_MILLIS]);
}

fn six_each(_: &HttpRequest) -> u32 {
    6
}

#[tokio::test]
async fn the_client_charges_the_cost_its_policy_names() {
    let pause = Arc::new(FakePause::at(START));
    let replies = (0..2).map(|_| Ok(HttpResponse::new(200, "{}"))).collect();
    let origin = Arc::new(FakeHttp::scripted(replies));
    let shared = Arc::new(RequestBudget::new(pause.clone(), settings()));
    let client = RateLimitedClient::new(origin, pause.clone(), RateLimitSettings::default())
        .with_budget(shared)
        .with_cost(six_each);
    client
        .send(HttpRequest::get("https://x.test/1"))
        .await
        .unwrap();
    client
        .send(HttpRequest::get("https://x.test/2"))
        .await
        .unwrap();
    assert_eq!(pause.sleeps(), vec![2 * REFILL_MILLIS]);
}

#[tokio::test]
async fn the_remaining_header_slows_the_client_down() {
    let pause = Arc::new(FakePause::at(START));
    let low = HttpResponse::new(200, "{}").with_header("x-ratelimit-remaining", "6");
    let replies = vec![
        Ok(low),
        Ok(HttpResponse::new(200, "{}")),
        Ok(HttpResponse::new(200, "{}")),
        Ok(HttpResponse::new(200, "{}")),
        Ok(HttpResponse::new(200, "{}")),
        Ok(HttpResponse::new(200, "{}")),
    ];
    let origin = Arc::new(FakeHttp::scripted(replies));
    let client = RateLimitedClient::new(origin, pause.clone(), RateLimitSettings::default());
    for index in 0..6 {
        client
            .send(HttpRequest::get(format!("https://x.test/{index}")))
            .await
            .unwrap();
    }
    assert!(!pause.sleeps().is_empty());
}

#[tokio::test]
async fn background_work_is_held_to_its_own_slower_pace() {
    let pause = Arc::new(FakePause::at(0));
    let budget = RequestBudget::new(pause.clone(), BudgetSettings::default());
    budget.take_cost(Lane::Background, 5).await;
    assert!(pause.sleeps().is_empty());
    budget.take_cost(Lane::Background, 5).await;
    let waited: u64 = pause.sleeps().iter().sum();
    assert_eq!(waited, 37_500);
}

#[tokio::test]
async fn the_screen_is_not_slowed_by_the_background_pace() {
    let pause = Arc::new(FakePause::at(0));
    let budget = RequestBudget::new(pause.clone(), BudgetSettings::default());
    budget.take_cost(Lane::Background, 5).await;
    budget.take_cost(Lane::Screen, 3).await;
    assert!(pause.sleeps().is_empty());
}

#[tokio::test]
async fn work_beside_the_screen_leaves_the_same_reserve_but_has_no_slow_pace() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Aside, 7).await;
    assert!(pause.sleeps().is_empty());
    take_many(&budget, Lane::Screen, 3).await;
    assert!(pause.sleeps().is_empty());
    budget.take(Lane::Aside).await;
    assert!(pause.sleeps().iter().sum::<u64>() >= 4 * REFILL_MILLIS);
}
