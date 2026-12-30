import NetworkExtension

/// System VPN tunnel entry point (separate appex target in Xcode).
///
/// IMPORTANT: iOS will only run this inside a NetworkExtension app
/// extension with Apple's VPN entitlement. The data plane itself
/// (WireGuard/OpenVPN/Xray-core) must be linked here — a Rust static
/// library that only parses configs cannot move packets by itself.
/// Plug in one of:
///   * wireguard-apple (`WireGuardKit`) for WireGuard configs,
///   * OpenVPN tunnel library (`tunnel-provider` / AppExtension) for .ovpn,
///   * sing-box/Xray iOS build exposed as a PacketTunnelProvider.
/// The Rust core already hands you `config` (URI / .ovpn text) per server.
class PacketTunnelProvider: NEPacketTunnelProvider {
    override func startTunnel(options: [String: NSObject]? = nil,
                              completionHandler: @escaping (Error?) -> Void) {
        let cfg = (protocolConfiguration as? NETunnelProviderProtocol)?
            .providerConfiguration ?? [:]
        // TODO(tunnel): build TUN settings from cfg["config"] with the
        // linked tunnel engine, call setTunnelNetworkSettings(...), then
        // completionHandler(nil). Until then, fail loudly instead of
        // pretending traffic is protected:
        completionHandler(NSError(
            domain: "VPNClient", code: 1,
            userInfo: [NSLocalizedDescriptionKey:
                "Tunnel engine not linked yet — see PacketTunnelProvider.swift TODO"]))
    }
    override func stopTunnel(with reason: NEProviderStopReason,
                             completionHandler: @escaping () -> Void) {
        completionHandler()
    }
}
