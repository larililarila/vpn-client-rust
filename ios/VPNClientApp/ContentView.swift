import SwiftUI

struct ContentView: View {
    @State private var servers: [VPNServer] = []
    @State private var selected: VPNServer?
    @State private var connected = false
    @State private var loading = false
    @State private var subscriptionURL = ""
    @State private var query = ""

    private var filtered: [VPNServer] {
        query.isEmpty ? servers
            : servers.filter { "\($0.country) \($0.host) \($0.protocolType)".localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                connectButton
                subscriptionField
                serverList
            }
            .navigationTitle("VPN")
            .searchable(text: $query, prompt: "Страна или сервер")
            .task { await reload() }
            .refreshable { await reload() }
        }
    }

    private var connectButton: some View {
        Button {
            guard let s = selected else { return }
            connected.toggle()
            VPNManager.shared.start(server: s, enable: connected)
        } label: {
            VStack(spacing: 6) {
                Image(systemName: connected ? "shield.checkered" : "shield")
                    .font(.system(size: 44))
                Text(connected ? "Подключено" : "Подключить")
                    .font(.headline)
                if let s = selected {
                    Text("\(s.flag) \(s.country.isEmpty ? s.host : s.country) • \(s.protocolType) • \(s.pingLabel)")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Выберите сервер ниже").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 20)
            .background((connected ? Color.green : Color.blue).opacity(0.15), in: RoundedRectangle(cornerRadius: 20))
        }
        .disabled(selected == nil)
    }

    private var subscriptionField: some View {
        HStack {
            TextField("Ссылка подписки (vless/vmess/trojan…)", text: $subscriptionURL)
                .textFieldStyle(.roundedBorder).autocapitalization(.none)
            Button("Загрузить") { Task { await loadSubscription() } }
                .disabled(subscriptionURL.isEmpty)
        }.padding(.horizontal)
    }

    private var serverList: some View {
        List(filtered, selection: $selected) { s in
            HStack(spacing: 12) {
                Text(s.flag.isEmpty ? "🌍" : s.flag).font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.name.isEmpty ? s.host : s.name).lineLimit(1)
                    Text("\(s.country) • \(s.protocolType) • \(s.source)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(s.pingLabel).font(.caption.bold())
                        .foregroundStyle(pingColor(s.pingMs))
                    if let m = s.speedMbps { Text("\(m) Mbps").font(.caption2).foregroundStyle(.secondary) }
                }
            }.tag(s)
        }
        .overlay { if loading { ProgressView("Загружаем бесплатные серверы…") } }
    }

    private func pingColor(_ ms: Int?) -> Color {
        guard let ms else { return .secondary }
        return ms < 80 ? .green : ms < 200 ? .orange : .red
    }
    private func reload() async {
        loading = true; defer { loading = false }
        servers = await RustBridge.fetchServers()
        if selected == nil { selected = servers.first }
    }
    private func loadSubscription() async {
        loading = true; defer { loading = false }
        servers = await RustBridge.fetchSubscription(subscriptionURL)
        if selected == nil { selected = servers.first }
    }
}
