//! Desktop demo: `cargo run` — fetches real VPNGate servers, pings them,
//! prints the fastest. On iPhone the same core is called via `src/ffi.rs`.

fn main() {
    println!("Fetching free servers (VPNGate)…");
    let servers = vpn_client::load_free_servers(30);
    if servers.is_empty() {
        println!("No reachable servers right now. Check network and retry.");
        return;
    }
    println!("{:<4} {:<22} {:<8} {:<10} {}", "№", "Host", "Country", "Ping", "Speed");
    for (i, s) in servers.iter().enumerate() {
        println!(
            "{:<4} {:<22} {:<8} {:<10} {:?} Mbps  [{}]",
            i + 1,
            s.host,
            s.country_code,
            s.ping_label(),
            s.speed_mbps,
            s.protocol.as_str()
        );
    }
}
