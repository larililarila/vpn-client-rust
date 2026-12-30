use crate::server::Server;
use std::net::{TcpStream, ToSocketAddrs};
use std::time::{Duration, Instant};

/// TCP-connect ping (port 443/1194 etc. as stored in the server entry).
pub fn ping(s: &Server) -> Option<u32> {
    let addr = (s.host.as_str(), s.port)
        .to_socket_addrs()
        .ok()?
        .next()?;
    let start = Instant::now();
    TcpStream::connect_timeout(&addr, Duration::from_secs(3)).ok()?;
    Some(start.elapsed().as_millis() as u32)
}

/// Ping at most `limit` servers, preferring those VPNGate already ranked
/// fast (smallest reported ping first) to keep this quick on iPhone.
pub fn ping_all(servers: &mut [Server], limit: usize) {
    let mut idx: Vec<usize> = (0..servers.len()).collect();
    idx.sort_by_key(|&i| servers[i].ping_ms.unwrap_or(u32::MAX));
    idx.truncate(limit.max(1));
    for i in idx {
        if servers[i].ping_ms.is_none() {
            servers[i].ping_ms = ping(&servers[i]);
        }
    }
}
