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

/// One-shot helper used by the desktop demo and by the iOS FFI layer:
/// fetch VPNGate, ping the fastest candidates, return them sorted by ping.
pub fn load_free_servers(limit: usize) -> Vec<Server> {
    let mut servers = fetch::fetch_vpngate().unwrap_or_default();
    if servers.is_empty() {
        servers = server::demo_servers();
    }
    ping::ping_all(&mut servers, limit);
    servers.retain(|s| s.ping_ms.is_some());
    servers.sort_by_key(|s| s.ping_ms.unwrap_or(u32::MAX));
    servers
}
