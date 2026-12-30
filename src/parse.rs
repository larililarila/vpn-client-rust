use crate::server::{Protocol, Server};
use base64::{engine::general_purpose::STANDARD, Engine};

/// Parse a subscription body: either plain lines or one base64 blob.
pub fn parse_subscription_text(body: &str, source: &str) -> Vec<Server> {
    let trimmed = body.trim();
    // Many providers return the whole list base64-encoded on a single line.
    let first = trimmed.lines().next().unwrap_or("");
    let text: String = if !first.contains("://") {
        match STANDARD.decode(trimmed) {
            Ok(bytes) => String::from_utf8_lossy(&bytes).into_owned(),
            Err(_) => trimmed.to_string(),
        }
    } else {
        trimmed.to_string()
    };
    let mut out: Vec<Server> = text
        .lines()
        .filter_map(|line| parse_uri(line.trim(), source))
        .collect();
    // Providers often repeat the same node many times — show it once.
    let mut seen = std::collections::HashSet::new();
    out.retain(|s| seen.insert(s.config.clone()));
    out
}

fn parse_uri(uri: &str, source: &str) -> Option<Server> {
    let (proto, rest) = uri.split_once("://")?;
    let protocol = match proto.to_ascii_lowercase().as_str() {
        "vless" => Protocol::Vless,
        "vmess" => Protocol::Vmess,
        "trojan" => Protocol::Trojan,
        "ss" => Protocol::Shadowsocks,
        "wg" | "wireguard" => Protocol::Wireguard,
        _ => return None,
    };

    // vmess://<base64 json {add,port,ps,...}>
    if protocol == Protocol::Vmess {
        if let Ok(bytes) = STANDARD.decode(rest.trim()) {
            if let Ok(v) = serde_json::from_slice::<serde_json::Value>(&bytes) {
                let host = v["add"].as_str().unwrap_or_default().to_string();
                let port = v["port"].as_u64().unwrap_or(443) as u16;
                let name = v["ps"].as_str().unwrap_or(&host).to_string();
                return Some(Server {
                    id: format!("vmess-{host}:{port}"),
                    name,
                    country: String::new(),
                    country_code: String::new(),
                    protocol,
                    host,
                    port,
                    config: uri.to_string(),
                    ping_ms: None,
                    speed_mbps: None,
                    source: source.to_string(),
                });
            }
        }
        return None;
    }

    // vless/trojan/ss/wg: [user@]host:port[#name]  (ss user part is base64)
    let (main, name) = match rest.split_once('#') {
        Some((m, n)) => (m, percent_decode(n)),
        None => (rest, String::new()),
    };
    let hostport = main.rsplit('@').next().unwrap_or(main);
    let hostport = hostport.split('?').next().unwrap_or(hostport);
    let (host, port) = hostport.rsplit_once(':')?;
    let port: u16 = port.parse().ok()?;
    let host = host.trim_matches(['[', ']']).to_string();
    if host.is_empty() {
        return None;
    }
    Some(Server {
        id: format!("{proto}-{host}:{port}"),
        name: if name.is_empty() { host.clone() } else { name },
        country: String::new(),
        country_code: String::new(),
        protocol,
        host,
        port,
        config: uri.to_string(),
        ping_ms: None,
        speed_mbps: None,
        source: source.to_string(),
    })
}

fn percent_decode(s: &str) -> String {
    let bytes = s.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'%' && i + 2 < bytes.len() {
            if let Ok(b) = u8::from_str_radix(&s[i + 1..i + 3], 16) {
                out.push(b);
                i += 3;
                continue;
            }
        }
        out.push(bytes[i]);
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_vless() {
        let s = parse_uri("vless://uuid-123@de.example.com:443?security=tls#Berlin%201", "sub")
            .unwrap();
        assert_eq!(s.host, "de.example.com");
        assert_eq!(s.port, 443);
        assert_eq!(s.name, "Berlin 1");
    }

    #[test]
    fn parses_vpngate_csv() {
        let csv = "*vpnserver,1.2.3.4,100,25,50000000,Germany,DE,1,1,1,1,1,1,1,op,msg,\n";
        let v = crate::fetch::parse_vpngate_csv(csv);
        assert_eq!(v.len(), 1);
        assert_eq!(v[0].country_code, "DE");
        assert_eq!(v[0].speed_mbps, Some(50));
    }
}
