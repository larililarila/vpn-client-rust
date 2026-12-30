import SwiftUI

private extension Color {
    static let bgDeep = Color(red: 0.04, green: 0.05, blue: 0.13)
    static let cardFill = Color.white.opacity(0.07)
    static let accentCyan = Color(red: 0.13, green: 0.83, blue: 0.93)
    static let accentViolet = Color(red: 0.60, green: 0.34, blue: 0.97)
    static let mintGreen = Color(red: 0.27, green: 0.93, blue: 0.66)
}

struct ContentView: View {
    @State private var servers: [VPNServer] = []
    @State private var selected: VPNServer?
    @State private var connected = false
    @State private var loading = false
    @State private var subscriptionURL = ""
    @State private var query = ""

    private var filtered: [VPNServer] {
        query.isEmpty ? servers
            : servers.filter { "\($0.country) \($0.host) \($0.protocolType) \($0.name)".localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                connectCard
                if let s = selected { statsRow(s) }
                subscriptionCard
                serversSection
            }
            .padding(20)
        }
        .background(
            LinearGradient(colors: [.bgDeep, Color(red: 0.13, green: 0.08, blue: 0.30)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .preferredColorScheme(.dark)
        .task { await reload() }
        .refreshable { await reload() }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Text("В")
                .font(.system(size: 26, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(LinearGradient(colors: [.accentCyan, .accentViolet],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Впничка")
                    .font(.title2.bold()).foregroundStyle(.white)
                Text("бесплатные серверы • без лимитов")
                    .font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
            if loading { ProgressView().tint(.white) }
        }
    }

    // MARK: - Connect button

    private var connectCard: some View {
        VStack(spacing: 16) {
            Button(action: toggleConnect) {
                ZStack {
                    if connected {
                        Circle()
                            .stroke(Color.mintGreen.opacity(0.35), lineWidth: 10)
                            .frame(width: 200, height: 200)
                    }
                    Circle()
                        .fill(LinearGradient(
                            colors: connected ? [.mintGreen, .accentCyan] : [.accentViolet, .accentCyan],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 168, height: 168)
                        .shadow(color: (connected ? Color.mintGreen : Color.accentViolet).opacity(0.5),
                                radius: 24, y: 10)
                    Image(systemName: connected ? "shield.checkered" : "power")
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)
            .disabled(selected == nil)
            .opacity(selected == nil ? 0.5 : 1)

            Text(connected ? "Подключено — трафик защищён" : "Нажмите, чтобы подключиться")
                .font(.headline).foregroundStyle(.white)

            if let s = selected {
                HStack(spacing: 6) {
                    Text(s.flag.isEmpty ? "🌍" : s.flag)
                    Text(s.country.isEmpty ? s.host : s.country)
                    Text("•").foregroundStyle(.white.opacity(0.4))
                    Text(s.protocolType)
                    Text("•").foregroundStyle(.white.opacity(0.4))
                    Text(s.pingLabel)
                }
                .font(.subheadline).foregroundStyle(.white.opacity(0.75))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Color.white.opacity(0.08), in: Capsule())
            } else {
                Text("Выберите сервер из списка ниже")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private func statsRow(_ s: VPNServer) -> some View {
        HStack(spacing: 12) {
            StatCard(icon: "gauge.with.dots.needle.50percent", title: "Пинг", value: s.pingLabel)
            StatCard(icon: "bolt.fill", title: "Протокол", value: s.protocolType)
            StatCard(icon: "speedometer", title: "Скорость",
                     value: s.speedMbps.map { "\($0) Mbps" } ?? "—")
        }
    }

    // MARK: - Subscription

    private var subscriptionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Свои серверы по подписке", systemImage: "link")
                .font(.subheadline.bold()).foregroundStyle(.white)
            HStack(spacing: 10) {
                TextField("vless://… vmess://… trojan://…", text: $subscriptionURL)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                Button("Загрузить") { Task { await loadSubscription() } }
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(LinearGradient(colors: [.accentCyan, .accentViolet],
                                               startPoint: .leading, endPoint: .trailing),
                                in: Capsule())
                    .disabled(subscriptionURL.isEmpty || loading)
            }
            Text("Ссылка на список серверов (подписку) — добавим их в общий список.")
                .font(.caption).foregroundStyle(.white.opacity(0.55))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    // MARK: - Servers

    private var serversSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Серверы").font(.title3.bold()).foregroundStyle(.white)
                Spacer()
                Text("\(filtered.count)").font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Color.white.opacity(0.1), in: Capsule())
            }
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.white.opacity(0.45))
                TextField("Страна, название или IP…", text: $query)
                    .foregroundStyle(.white)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))

            if filtered.isEmpty && !loading {
                Text("Серверы не нашлись. Потяните вниз, чтобы обновить, или загрузите подписку выше.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else {
                ForEach(filtered) { s in
                    ServerRow(server: s, isSelected: selected?.id == s.id) { selected = s }
                }
            }
        }
    }

    // MARK: - Actions

    private func toggleConnect() {
        guard let s = selected else { return }
        connected.toggle()
        VPNManager.shared.start(server: s, enable: connected)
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

// MARK: - Subviews

private struct StatCard: View {
    var icon: String
    var title: String
    var value: String
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(.accentCyan)
            Text(value).font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
            Text(title).font(.caption2).foregroundStyle(.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}

private struct ServerRow: View {
    var server: VPNServer
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(server.flag.isEmpty ? "🌍" : server.flag)
                    .font(.system(size: 24))
                    .frame(width: 38)
                VStack(alignment: .leading, spacing: 3) {
                    Text(server.name.isEmpty ? server.host : server.name)
                        .font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
                    Text(server.country.isEmpty
                         ? "\(server.protocolType) • \(server.source)"
                         : "\(server.country) • \(server.protocolType) • \(server.source)")
                        .font(.caption).foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 5) {
                    Text(server.pingLabel)
                        .font(.caption.bold()).foregroundStyle(pingColor)
                    signalBars
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 13)
            .background(isSelected ? Color.accentViolet.opacity(0.25) : Color.cardFill,
                        in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(isSelected ? Color.accentCyan : Color.white.opacity(0.08),
                        lineWidth: isSelected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }

    private var pingColor: Color {
        guard let ms = server.pingMs else { return .white.opacity(0.5) }
        return ms < 80 ? .mintGreen : ms < 200 ? .orange : .red
    }

    private var filledBars: Int {
        guard let ms = server.pingMs else { return 0 }
        return ms < 60 ? 4 : ms < 120 ? 3 : ms < 250 ? 2 : 1
    }

    private var signalBars: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .fill(i < filledBars ? pingColor : Color.white.opacity(0.18))
                    .frame(width: 4, height: CGFloat(5 + i * 3))
            }
        }
    }
}
