use hyper::Request;
use std::net::IpAddr;

/// Endings of names that only exist in local networks.
const LOCAL_SUFFIXES: [&str; 7] = [
    ".local",
    ".lan",
    ".home",
    ".internal",
    ".home.arpa",
    ".localdomain",
    ".ts.net",
];

/// Whether the request addresses this device by an IP address or a local name.
///
/// A website can point its own domain to the address of this device (DNS rebinding).
/// The browser then lets the website read the responses of this server, as both seem to
/// be the same site. Such requests carry the domain of the website in the `Host` header.
///
/// Only needed without TLS: with TLS, the certificate does not match the domain.
pub(crate) fn is_local<T>(req: &Request<T>) -> bool {
    let host = match req.uri().host() {
        Some(host) => host,
        None => match req.headers().get(hyper::header::HOST) {
            Some(host) => match host.to_str() {
                Ok(host) => host,
                Err(_) => return false,
            },
            // Browsers always send it.
            None => return true,
        },
    };
    is_local_host(host)
}

fn is_local_host(host: &str) -> bool {
    // An IPv6 address is enclosed in brackets, only the rest may contain a port.
    if host.starts_with('[') {
        return true;
    }
    let name = host.split(':').next().unwrap_or_default();
    let name = name.trim_end_matches('.').to_ascii_lowercase();
    name.parse::<IpAddr>().is_ok()
        || !name.contains('.')
        || LOCAL_SUFFIXES.iter().any(|suffix| name.ends_with(suffix))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_local_hosts() {
        for host in [
            "192.168.1.5:53317",
            "10.0.0.1",
            "[fe80::1]:53317",
            "localhost:53317",
            "My-Phone",
            "my-phone.local:53317",
            "phone.tail1234.ts.net",
        ] {
            assert!(is_local_host(host), "{host}");
        }
        for host in [
            "evil.example:53317",
            "192.168.1.5.nip.io",
            "local.evil.com.",
            "evil-local.com",
        ] {
            assert!(!is_local_host(host), "{host}");
        }
    }
}
