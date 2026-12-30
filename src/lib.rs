//! Rust core for the iPhone VPN client.
//!
//! Responsibilities (pure Rust, no Apple frameworks here):
//! - fetch free servers from open sources (VPNGate API + user subscriptions),
//! - parse `vless:// vmess:// trojan:// ss://` URIs and OpenVPN configs,
//! - measure TCP ping and sort servers.
//!
//! The actual iOS tunnel lives in Swift (`PacketTunnelProvider` /
//! NetworkExtension) — Apple does not allow a raw Rust binary to act as a
//! system VPN on iPhone. See README.md.

pub mod ffi;
pub mod fetch;
pub mod parse;
pub mod ping;
pub mod server;

pub use server::{Protocol, Server};

/// Public subscription aggregators fetched automatically at launch,
/// alongside VPNGate. Failures are ignored — whatever responded is used.
const AUTO_SUBSCRIPTIONS: &[&str] = &[
    "https://raw.githubusercontent.com/freefq/free/master/v2",
    "https://raw.githubusercontent.com/Auuuush/Free-Proxy-List-Manager/main/vmess.txt",
    "https://raw.githubusercontent.com/Barabama/FreeProxy/main/sub_vmess.txt",
];

fn dedup(servers: &mut Vec<Server>) {
    let mut seen = std::collections::HashSet::new();
    servers.retain(|s| seen.insert(format!("{}:{}:{}", s.host, s.port, s.protocol.as_str())));
}

/// One-shot helper used by the desktop demo and by the iOS FFI layer:
/// fetch free servers from open sources immediately (VPNGate + public
/// subscription aggregators, in parallel), ping the fastest candidates
/// in parallel, return them sorted by ping.
pub fn load_free_servers(limit: usize) -> Vec<Server> {
    let fetched: Vec<Vec<Server>> = std::thread::scope(|scope| {
        let mut handles = Vec::new();
        handles.push(scope.spawn(|| fetch::fetch_vpngate().unwrap_or_default()));
        for url in AUTO_SUBSCRIPTIONS {
            let u = (*url).to_string();
            handles.push(scope.spawn(move || fetch::fetch_subscription(&u).unwrap_or_default()));
        }
        handles
            .into_iter()
            .map(|h| h.join().unwrap_or_default())
            .collect()
    });
    let mut servers: Vec<Server> = fetched.into_iter().flatten().collect();
    dedup(&mut servers);
    if servers.is_empty() {
        servers = server::demo_servers();
    }
    ping::ping_all(&mut servers, limit);
    servers.sort_by_key(|s| s.ping_ms.unwrap_or(u32::MAX));
    // Keep unresponsive ones only when almost nothing answered, so the
    // list at launch is never empty just because ping failed everywhere.
    let alive = servers.iter().filter(|s| s.ping_ms.is_some()).count();
    if alive >= 5 {
        servers.retain(|s| s.ping_ms.is_some());
    }
    servers.truncate(limit.max(30));
    servers
}
