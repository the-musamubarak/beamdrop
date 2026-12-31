use crate::http::server::common::error::AppError;
use hyper::StatusCode;
use lru::LruCache;
use std::collections::{HashMap, VecDeque};
use std::net::IpAddr;
use std::num::NonZeroUsize;
use std::time::{Duration, Instant};
use tokio::sync::Mutex;

/// Maximum failed PIN attempts per IP before requests are blocked with 429.
const MAX_PIN_ATTEMPTS: u32 = 3;

/// Maximum failed PIN attempts of all IPs together within [`TOTAL_WINDOW`].
///
/// A single peer can use many addresses, especially with IPv6, so the limit per IP
/// alone would not stop it from trying all PINs. While this limit is reached, even
/// the correct PIN is refused, as the response would otherwise still confirm a guess.
const MAX_TOTAL_PIN_ATTEMPTS: usize = 20;
const TOTAL_WINDOW: Duration = Duration::from_secs(10 * 60);

/// The failed PIN attempts of all clients.
pub(crate) struct PinAttempts(Mutex<Attempts>);

struct Attempts {
    /// Maps client IPs to the number of failed attempts.
    per_ip: LruCache<IpAddr, u32>,

    /// When the failed attempts within [`TOTAL_WINDOW`] happened, oldest first.
    recent: VecDeque<Instant>,
}

impl PinAttempts {
    pub(crate) fn new() -> Self {
        Self(Mutex::new(Attempts {
            per_ip: LruCache::new(NonZeroUsize::new(200).unwrap()),
            recent: VecDeque::new(),
        }))
    }
}

/// Checks the `pin` query parameter against the required PIN (if any).
pub(crate) async fn check_pin(
    required_pin: Option<&str>,
    pin_attempts: &PinAttempts,
    query: &HashMap<String, String>,
    ip: IpAddr,
) -> Result<(), AppError> {
    let Some(required_pin) = required_pin else {
        return Ok(());
    };

    let mut attempts = pin_attempts.0.lock().await;
    while attempts
        .recent
        .front()
        .is_some_and(|failed_at| failed_at.elapsed() > TOTAL_WINDOW)
    {
        attempts.recent.pop_front();
    }

    let count = attempts.per_ip.get(&ip).copied().unwrap_or(0);
    if count >= MAX_PIN_ATTEMPTS || attempts.recent.len() >= MAX_TOTAL_PIN_ATTEMPTS {
        return Err(AppError::Message(
            StatusCode::TOO_MANY_REQUESTS,
            "Too many requests".to_string(),
        ));
    }

    match query.get("pin") {
        Some(pin) if pin == required_pin => {
            attempts.per_ip.pop(&ip);
            Ok(())
        }
        Some(_) => {
            attempts.per_ip.put(ip, count + 1);
            attempts.recent.push_back(Instant::now());
            Err(AppError::Message(
                StatusCode::UNAUTHORIZED,
                "Invalid PIN".to_string(),
            ))
        }
        None => Err(AppError::Message(
            StatusCode::UNAUTHORIZED,
            "PIN required".to_string(),
        )),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_guessing_from_many_addresses_is_limited() {
        let attempts = PinAttempts::new();
        let query = |pin: &str| HashMap::from([("pin".to_string(), pin.to_string())]);
        let ip = |n: usize| IpAddr::from([10, 0, 0, n as u8]);

        for n in 0..MAX_TOTAL_PIN_ATTEMPTS {
            let result = check_pin(Some("1234"), &attempts, &query("0000"), ip(n)).await;
            assert!(matches!(
                result,
                Err(AppError::Message(StatusCode::UNAUTHORIZED, _))
            ));
        }

        let result = check_pin(Some("1234"), &attempts, &query("1234"), ip(200)).await;
        assert!(matches!(
            result,
            Err(AppError::Message(StatusCode::TOO_MANY_REQUESTS, _))
        ));
    }
}
