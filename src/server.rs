use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Protocol {
    OpenVpn,
    Vless,
    Vmess,
    Trojan,
    Shadowsocks,
    Wireguard,
}

impl Protocol {
    pub fn as_str(&self) -> &'static str {
        match self {
            Protocol::OpenVpn => "OpenVPN",
            Protocol::Vless => "VLESS",
            Protocol::Vmess => "VMess",
            Protocol::Trojan => "Trojan",
            Protocol::Shadowsocks => "Shadowsocks",
            Protocol::Wireguard => "WireGuard",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Server {
    pub id: String,
    pub name: String,
    pub country: String,
    pub country_code: String,
    pub protocol: Protocol,
    pub host: String,
    pub port: u16,
    /// Original URI (vless://...) or, for VPNGate, the decoded .ovpn text.
    pub config: String,
    pub ping_ms: Option<u32>,
    pub speed_mbps: Option<u64>,
    pub source: String,
}

impl Server {
    pub fn ping_label(&self) -> String {
        match self.ping_ms {
            Some(ms) => format!("{ms} ms"),
            None => "—".to_string(),
        }
    }
}

/// Offline fallback so the UI / demo never shows an empty list when the
/// network (or VPNGate) is unavailable. These are placeholders, not real
/// endpoints — real servers come from `fetch::fetch_vpngate` / subscriptions.
pub fn demo_servers() -> Vec<Server> {
    ["DE", "NL", "JP", "US", "FI"]
        .iter()
        .map(|cc| Server {
            id: format!("demo-{cc}"),
            name: format!("Demo {cc}"),
            country: match *cc {
                "DE" => "Germany".into(),
                "NL" => "Netherlands".into(),
                "JP" => "Japan".into(),
                "US" => "United States".into(),
                _ => "Finland".into(),
            },
            country_code: cc.to_string(),
            protocol: Protocol::OpenVpn,
            host: format!("demo-{}.example.invalid", cc.to_lowercase()),
            port: 1194,
            config: String::new(),
            ping_ms: None,
            speed_mbps: None,
            source: "demo".into(),
        })
        .collect()
}
