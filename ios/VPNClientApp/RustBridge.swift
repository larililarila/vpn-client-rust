import Foundation

// Calls the Rust static library (src/ffi.rs -> libvpn_client.a).
// The C functions are declared in bridging-header.h — do not redeclare
// them here. Add the .a to the Xcode target's "Link Binary With Libraries".
enum RustBridge {
    static func fetchServers() async -> [VPNServer] {
        await Task.detached(priority: .userInitiated) {
            guard let ptr = vpn_fetch_servers_json(30) else { return [] }
            defer { vpn_free_string(ptr) }
            let json = String(cString: ptr)
            return (try? JSONDecoder().decode([VPNServer].self, from: Data(json.utf8))) ?? []
        }.value
    }

    static func fetchSubscription(_ url: String) async -> [VPNServer] {
        await Task.detached(priority: .userInitiated) {
            guard let ptr = vpn_fetch_subscription_json(url) else { return [] }
            defer { vpn_free_string(ptr) }
            let json = String(cString: ptr)
            return (try? JSONDecoder().decode([VPNServer].self, from: Data(json.utf8))) ?? []
        }.value
    }
}
