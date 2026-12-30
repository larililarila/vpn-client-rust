import Foundation
import NetworkExtension

/// Creates an NEVPNManager tunnel to our PacketTunnelProvider extension.
/// Requires: paid Apple Developer account + "Network Extensions" and
/// "Packet Tunnel" capabilities (VPN entitlement is approved by Apple).
final class VPNManager {
    static let shared = VPNManager()
    private let manager = NEVPNManager.shared()

    func start(server: VPNServer, enable: Bool) {
        let proto = NETunnelProviderProtocol()
        proto.serverAddress = server.host
        proto.providerBundleIdentifier = "com.example.vpnclient.PacketTunnel"
        proto.providerConfiguration = [
            "host": server.host,
            "port": server.port,
            "protocol": server.protocolType,
            "config": server.config, // URI or decoded .ovpn
        ]
        manager.protocolConfiguration = proto
        manager.localizedDescription = "Free VPN (Rust core)"
        manager.isEnabled = true
        manager.saveToPreferences { _ in
            if enable {
                try? self.manager.connection.startVPNTunnel()
            } else {
                self.manager.connection.stopVPNTunnel()
            }
        }
    }
}
