use std::future::Future;
use std::pin::Pin;
use std::sync::{Arc, Mutex};
use std::task::Poll;

use super::{
    BudgetSettings, FakeHttp, FakePause, HttpClient, HttpRequest, HttpResponse, Lane, LanedClient,
    Pause, RateLimitSettings, RateLimitedClient, RequestBudget,
};

const START: u64 = 5_000_000;
const REFILL_MILLIS: u64 = 2_400;

fn budget() -> (Arc<RequestBudget>, Arc<FakePause>) {
    let pause = Arc::new(FakePause::at(START));
    let budget = Arc::new(RequestBudget::new(pause.clone(), BudgetSettings::default()));
    (budget, pause)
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
async fn the_rate_stays_under_twenty_five_a_minute_after_the_burst() {
    let (budget, pause) = budget();
    take_many(&budget, Lane::Screen, 35).await;
    let waited: u64 = pause.sleeps().iter().sum();
    assert!(pause.now_millis() - START >= 60_000);
    assert_eq!(waited, 25 * REFILL_MILLIS);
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
    let shared = Arc::new(RequestBudget::new(pause.clone(), BudgetSettings::default()));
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
