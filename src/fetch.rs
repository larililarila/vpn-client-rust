use crate::server::Server;
use base64::{engine::general_purpose::STANDARD, Engine};

/// VPNGate's public CSV endpoint (the same one their iPhone app uses).
pub const VPNGATE_URL: &str = "https://www.vpngate.net/api/iphone/";

fn agent() -> ureq::Agent {
    agent_timeout(15)
}

fn agent_timeout(secs: u64) -> ureq::Agent {
    ureq::AgentBuilder::new()
        .timeout(std::time::Duration::from_secs(secs))
        .build()
}

/// Short display label for a subscription URL: just the host, never the
/// full URL (which contains the user's secret token).
pub fn source_label(url: &str) -> String {
    let s = url.split("://").last().unwrap_or(url);
    let host = s.split('/').next().unwrap_or(s);
    let host = host.split(':').next().unwrap_or(host);
    if host.is_empty() { "subscription".to_string() } else { host.to_string() }
}

/// Real port from a decoded .ovpn config (`remote <host> <port>`), else 1194.
fn ovpn_remote_port(config: &str) -> u16 {
    for line in config.lines() {
        let parts: Vec<&str> = line.split_whitespace().collect();
        if parts.len() >= 3 && parts[0] == "remote" {
            if let Ok(p) = parts[2].parse::<u16>() {
                return p;
            }
        }
    }
    1194
}

/// Fetch and parse VPNGate. CSV columns:
/// HostName,IP,Score,Ping,Speed,CountryLong,CountryShort,...,OpenVPN_ConfigData_Base64
pub fn fetch_vpngate() -> Result<Vec<Server>, String> {
    let body = agent()
        .get(VPNGATE_URL)
        .call()
        .map_err(|e| format!("VPNGate request failed: {e}"))?
        .into_string()
        .map_err(|e| format!("VPNGate body read failed: {e}"))?;
    Ok(parse_vpngate_csv(&body))
}

pub fn parse_vpngate_csv(body: &str) -> Vec<Server> {
    let mut out = Vec::new();
    for line in body.lines() {
        if !line.starts_with("*vpnserver") {
            continue;
        }
        let cols: Vec<&str> = line.trim_start_matches('*').split(',').collect();
        // HostName,IP,Score,Ping,Speed,CountryLong,CountryShort,...,ConfigB64(last)
        if cols.len() < 7 {
            continue;
        }
        let config_b64 = cols.last().copied().unwrap_or("");
        let config = STANDARD
            .decode(config_b64.trim())
            .map(|b| String::from_utf8_lossy(&b).into_owned())
            .unwrap_or_default();
        let speed_bps: u64 = cols[4].trim().parse().unwrap_or(0);
        let port = ovpn_remote_port(&config);
        out.push(Server {
            id: format!("vpngate-{}", cols[1]),
            name: cols[0].trim().to_string(),
            country: cols[5].trim().to_string(),
            country_code: cols[6].trim().to_string(),
            protocol: crate::server::Protocol::OpenVpn,
            host: cols[1].trim().to_string(),
            port,
            config,
            ping_ms: cols[3].trim().parse().ok(),
            speed_mbps: if speed_bps > 0 {
                Some(speed_bps / 1_000_000)
            } else {
                None
            },
            source: "VPNGate".into(),
        });
    }
    out
}

/// Fetch a user subscription URL (plain URI list or base64-encoded list).
pub fn fetch_subscription(url: &str) -> Result<Vec<Server>, String> {
    let body = agent_timeout(10)
        .get(url)
        .call()
        .map_err(|e| format!("subscription request failed: {e}"))?
        .into_string()
        .map_err(|e| format!("subscription body read failed: {e}"))?;
    let label = source_label(url);
    Ok(crate::parse::parse_subscription_text(&body, &label))
}
