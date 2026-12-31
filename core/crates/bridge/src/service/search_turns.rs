use std::collections::HashMap;
use std::future::Future;
use std::sync::Mutex;

use tokio::sync::watch;

use crate::error::{BridgeError, BridgeErrorKind};

#[derive(Default)]
pub struct SearchTurns {
    latest: Mutex<HashMap<String, watch::Sender<String>>>,
}

impl SearchTurns {
    fn begin(&self, group: &str, text: &str) -> watch::Receiver<String> {
        let mut latest = self.latest.lock().unwrap();
        let sender = latest
            .entry(group.to_string())
            .or_insert_with(|| watch::Sender::new(text.to_string()));
        sender.send_if_modified(|current| {
            let changed = current != text;
            if changed {
                *current = text.to_string();
            }
            changed
        });
        sender.subscribe()
    }

    pub async fn newest<T>(
        &self,
        group: &str,
        text: &str,
        work: impl Future<Output = Result<T, BridgeError>>,
    ) -> Result<T, BridgeError> {
        let mut turn = self.begin(group, text);
        tokio::select! {
            biased;
            done = work => done,
            _ = turn.wait_for(|current| current != text) => Err(BridgeError::new(
                BridgeErrorKind::Unavailable,
                "a newer search took over",
            )),
        }
    }
}

#[cfg(test)]
mod tests {
    use std::future::{pending, ready};

    use super::*;

    #[tokio::test]
    async fn a_newer_text_ends_the_older_search() {
        let turns = SearchTurns::default();
        let older = turns.newest("anime", "tok", pending::<Result<u8, _>>());
        let newer = async {
            tokio::task::yield_now().await;
            turns.newest("anime", "tokyo", ready(Ok(2))).await
        };
        let (older, newer) = tokio::join!(older, newer);
        assert_eq!(older.unwrap_err().kind, BridgeErrorKind::Unavailable);
        assert_eq!(newer.unwrap(), 2);
    }

    #[tokio::test]
    async fn another_group_or_the_same_text_changes_nothing() {
        let turns = SearchTurns::default();
        let slow = turns.newest("anime", "tokyo", async {
            for _ in 0..5 {
                tokio::task::yield_now().await;
            }
            Ok(1)
        });
        let others = async {
            tokio::task::yield_now().await;
            let same = turns.newest("anime", "tokyo", ready(Ok(2))).await;
            let staff = turns.newest("staff", "naru", ready(Ok(3))).await;
            (same, staff)
        };
        let (slow, (same, staff)) = tokio::join!(slow, others);
        assert_eq!((slow.unwrap(), same.unwrap(), staff.unwrap()), (1, 2, 3));
    }
}
