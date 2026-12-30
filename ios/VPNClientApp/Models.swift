import Foundation

// Mirrors `Server` in src/server.rs (serde_json keys must match).
struct VPNServer: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var country: String
    var countryCode: String
    var protocolType: String   // "protocol" on the wire, renamed below
    var host: String
    var port: Int
    var config: String         // URI or decoded .ovpn text
    var pingMs: Int?
    var speedMbps: Int?
    var source: String

    enum CodingKeys: String, CodingKey {
        case id, name, country, host, port, config, source
        case countryCode = "country_code"
        case protocolType = "protocol"
        case pingMs = "ping_ms"
        case speedMbps = "speed_mbps"
    }

    var pingLabel: String { pingMs.map { "\($0) ms" } ?? "—" }
    var flag: String {
        // Regional-indicator flag from ISO code, e.g. DE -> 🇩🇪
        countryCode.uppercased().unicodeScalars.compactMap {
            $0.value >= 65 && $0.value <= 90
                ? UnicodeScalar(0x1F1E6 + $0.value - 65) : nil
        }.map(String.init).joined()
    }
}
