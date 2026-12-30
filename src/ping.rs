use crate::server::Server;
use std::net::{TcpStream, ToSocketAddrs};
use std::time::{Duration, Instant};

fn ping_host(host: &str, port: u16) -> Option<u32> {
    let addr = (host, port).to_socket_addrs().ok()?.next()?;
    let start = Instant::now();
    TcpStream::connect_timeout(&addr, Duration::from_secs(2)).ok()?;
    Some(start.elapsed().as_millis() as u32)
}

/// TCP-connect ping; falls back to port 443 (many free servers only
/// listen there, and VPNGate configs do not always match the CSV port).
pub fn ping(s: &Server) -> Option<u32> {
    ping_host(&s.host, s.port)
        .or_else(|| if s.port != 443 { ping_host(&s.host, 443) } else { None })
}

/// Ping at most `limit` servers, preferring those already ranked fast
/// (smallest reported ping first). Runs in parallel batches of 10 so the
/// whole check takes a few seconds instead of up to a minute.
pub fn ping_all(servers: &mut [Server], limit: usize) {
    let mut idx: Vec<usize> = (0..servers.len()).collect();
    idx.sort_by_key(|&i| servers[i].ping_ms.unwrap_or(u32::MAX));
    idx.truncate(limit.max(1));
    for chunk in idx.chunks(10) {
        let results: Vec<(usize, Option<u32>)> = std::thread::scope(|scope| {
            let mut handles = Vec::new();
            for &i in chunk {
                let host = servers[i].host.clone();
                let port = servers[i].port;
                handles.push((
                    i,
                    scope.spawn(move || {
                        ping_host(&host, port)
                            .or_else(|| if port != 443 { ping_host(&host, 443) } else { None })
                    }),
                ));
            }
            handles
                .into_iter()
                .map(|(i, h)| (i, h.join().unwrap_or(None)))
                .collect()
        });
        for (i, ms) in results {
            if servers[i].ping_ms.is_none() {
                servers[i].ping_ms = ms;
            }
        }
    }
}
