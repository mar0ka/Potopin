import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: MaloadStore

    var body: some View {
        ZStack {
            GlassBackdrop(glow: store.glassGlow)

            Group {
                switch store.selectedTab {
                case .apps:
                    AppsView()
                case .logs:
                    LogsView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 86)

            VStack {
                Spacer()
                LiquidDock(selected: $store.selectedTab)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
            }
        }
    }
}

struct GlassBackdrop: View {
    let glow: Bool

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.04, blue: 0.09).ignoresSafeArea()
            if glow {
                Circle()
                    .fill(LinearGradient(colors: [.cyan, .blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 300, height: 300)
                    .blur(radius: 70)
                    .offset(x: -110, y: -240)

                Circle()
                    .fill(LinearGradient(colors: [.pink, .indigo, .teal], startPoint: .bottomLeading, endPoint: .topTrailing))
                    .frame(width: 320, height: 320)
                    .blur(radius: 80)
                    .offset(x: 120, y: 180)
            }
        }
    }
}

struct AppsView: View {
    @EnvironmentObject var store: MaloadStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HeaderCapsule(title: "maload", subtitle: "Apps • \(store.apps.count) entries")

                ForEach(store.apps) { item in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("\(item.tag) • \(item.version)")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.65))
                        }

                        Spacer()

                        actionButton(for: item)
                    }
                    .padding(16)
                    .glassCard(radius: 24)
                }
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private func actionButton(for item: RevivalApp) -> some View {
        switch item.state {
        case .idle:
            Button("Install") {
                store.installApp(id: item.id)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(.thinMaterial, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))

        case .installing(let progress):
            Text("\(Int(progress * 100))%")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(.cyan)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())

        case .installed:
            Button("Open") {
                store.openApp(id: item.id)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(Color.mint, in: Capsule())
        }
    }
}

struct LogsView: View {
    @EnvironmentObject var store: MaloadStore
    @State private var query = ""

    private var filteredLogs: [LogEntry] {
        if query.isEmpty { return store.logs }
        return store.logs.filter { $0.text.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(spacing: 12) {
            HeaderCapsule(
                title: "Logs",
                subtitle: store.autoStreamLogs ? "Streaming • \(filteredLogs.count) lines" : "Paused • \(filteredLogs.count) lines"
            )
            .padding(.horizontal, 18)
            .padding(.top, 18)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.white.opacity(0.6))
                TextField("Filter install / open / Octane...", text: $query)
                    .foregroundStyle(.white)
            }
            .padding(12)
            .glassCard(radius: 18)
            .padding(.horizontal, 18)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(filteredLogs) { entry in
                            Text(entry.text)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.88))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(entry.id)
                        }
                    }
                    .padding(14)
                }
                .onChange(of: store.logs.last?.id) { _, lastId in
                    guard store.autoScrollToBottom, query.isEmpty, let lastId else { return }
                    withAnimation(.linear(duration: 0.15)) {
                        proxy.scrollTo(lastId, anchor: .bottom)
                    }
                }
                .onAppear {
                    guard store.autoScrollToBottom, let lastId = filteredLogs.last?.id else { return }
                    proxy.scrollTo(lastId, anchor: .bottom)
                }
            }
            .glassCard(radius: 24)
            .padding(.horizontal, 18)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: MaloadStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HeaderCapsule(title: "Settings", subtitle: "maload preferences")

                VStack(spacing: 16) {
                    Toggle("Auto-stream logs", isOn: $store.autoStreamLogs)
                    Divider().overlay(.white.opacity(0.15))
                    Toggle("Auto-scroll to bottom", isOn: $store.autoScrollToBottom)
                    Divider().overlay(.white.opacity(0.15))
                    Toggle("Auto-jump to Logs", isOn: $store.autoJumpToLogs)
                    Divider().overlay(.white.opacity(0.15))
                    Toggle("Log line numbers", isOn: $store.verboseTimestamps)
                    Divider().overlay(.white.opacity(0.15))
                    Toggle("Liquid Glass glow", isOn: $store.glassGlow)
                }
                .foregroundStyle(.white)
                .padding(18)
                .glassCard(radius: 24)

                Button("Regenerate 3000 logs") {
                    store.seedLogs(count: 3000)
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .foregroundStyle(.white)
                .glassCard(radius: 20)

                Button("Reset Install states") {
                    store.resetStates()
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .foregroundStyle(.cyan)
                .glassCard(radius: 20)
            }
            .padding(18)
        }
    }
}

struct HeaderCapsule: View {
    let title: String
    let subtitle: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassCard(radius: 24)
    }
}

struct LiquidDock: View {
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 6) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                        selected = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 16, weight: .semibold))
                        Text(tab.title)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(selected == tab ? .white : .white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if selected == tab {
                            Capsule()
                                .fill(.thinMaterial)
                                .overlay(Capsule().stroke(.white.opacity(0.45), lineWidth: 1))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .glassCard(radius: 30)
    }
}

private extension View {
    func glassCard(radius: CGFloat) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.45), .white.opacity(0.08), .cyan.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}
