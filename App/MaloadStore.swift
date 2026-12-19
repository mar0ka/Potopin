import SwiftUI

enum AppTab: Int, CaseIterable {
    case apps = 0
    case logs = 1
    case settings = 2

    var title: String {
        switch self {
        case .apps: return "Apps"
        case .logs: return "Logs"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .apps: return "square.grid.2x2.fill"
        case .logs: return "terminal.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct LogEntry: Identifiable, Equatable {
    let id: Int
    let text: String
}

struct RevivalApp: Identifiable {
    let id = UUID()
    let name: String
    let tag: String
    let version: String
    var state: InstallState = .idle
}

enum InstallState: Equatable {
    case idle
    case installing(Double)
    case installed
}

@MainActor
final class MaloadStore: ObservableObject {
    @Published var selectedTab: AppTab = .apps
    @Published var autoJumpToLogs = true
    @Published var autoStreamLogs = true {
        didSet {
            if autoStreamLogs {
                startLogStream()
            } else {
                streamTask?.cancel()
                streamTask = nil
            }
        }
    }
    @Published var autoScrollToBottom = true
    @Published var verboseTimestamps = true
    @Published var glassGlow = true

    @Published var apps: [RevivalApp] = [
        RevivalApp(name: "Octane", tag: "Core Client", version: "2.640.1"),
        RevivalApp(name: "BloxEra 2016", tag: "Roblox Revival", version: "2016.09.4"),
        RevivalApp(name: "StudVault", tag: "Roblox Revival", version: "2018.11.2"),
        RevivalApp(name: "RetrobloxX", tag: "Roblox Revival", version: "2014.05.8"),
        RevivalApp(name: "BrickForge", tag: "Roblox Revival", version: "2017.03.1"),
        RevivalApp(name: "TixPulse", tag: "Roblox Revival", version: "2015.12.6"),
        RevivalApp(name: "Guestline", tag: "Roblox Revival", version: "2013.08.3")
    ]

    @Published var logs: [LogEntry] = []

    private var nextId = 1
    private var streamTask: Task<Void, Never>?

    init() {
        seedLogs(count: 3000)
        startLogStream()
    }

    func startLogStream() {
        streamTask?.cancel()
        guard autoStreamLogs else { return }

        let actions = ["install", "open", "verify", "mount", "cache", "hook"]
        let names = ["Octane", "BloxEra 2016", "StudVault", "RetrobloxX", "BrickForge", "TixPulse", "Guestline"]

        streamTask = Task { @MainActor [weak self] in
            var tick = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 350_000_000)
                guard let self, self.autoStreamLogs else { break }
                tick += 1
                let app = names[tick % names.count]
                let action = actions[(tick * 2) % actions.count]
                let pct = ((tick * 17) % 89) + 11
                self.appendLog("\(action) \(app): stream \(pct)% ok")
            }
        }
    }

    func seedLogs(count: Int) {
        let actions = ["install", "open", "verify", "mount", "cache", "sign-check"]
        let names = ["Octane", "BloxEra 2016", "StudVault", "RetrobloxX", "BrickForge", "TixPulse", "Guestline"]
        var generated: [LogEntry] = []
        generated.reserveCapacity(count)

        for i in 1...count {
            let app = names[i % names.count]
            let action = actions[(i * 3) % actions.count]
            let line = String(format: "[%04d] %@ -> %@ (%@: ok)", i, action, app, i % 2 == 0 ? "payload" : "manifest")
            generated.append(LogEntry(id: i, text: line))
        }
        nextId = count + 1
        logs = generated
    }

    func appendLog(_ text: String) {
        let id = nextId
        nextId += 1
        let prefix = verboseTimestamps ? String(format: "[%04d] ", id) : ""
        logs.append(LogEntry(id: id, text: prefix + text))
    }

    func installApp(id: UUID) {
        guard let index = apps.firstIndex(where: { $0.id == id }) else { return }
        let appName = apps[index].name
        apps[index].state = .installing(0.15)
        appendLog("install \(appName): queued package")

        Task { @MainActor in
            for step in [0.45, 0.78, 1.0] {
                try? await Task.sleep(nanoseconds: 280_000_000)
                guard let currentIdx = apps.firstIndex(where: { $0.id == id }) else { return }
                apps[currentIdx].state = .installing(step)
                appendLog("install \(appName): progress \(Int(step * 100))%")
            }

            guard let finalIdx = apps.firstIndex(where: { $0.id == id }) else { return }
            apps[finalIdx].state = .installed
            appendLog("install \(appName): completed -> ready to open")

            if autoJumpToLogs {
                selectedTab = .logs
            }
        }
    }

    func openApp(id: UUID) {
        guard let app = apps.first(where: { $0.id == id }) else { return }
        appendLog("open \(app.name): launching container (\(app.version))")
        appendLog("open \(app.name): attached runtime hooks")
        if autoJumpToLogs {
            selectedTab = .logs
        }
    }

    func resetStates() {
        for i in apps.indices {
            apps[i].state = .idle
        }
        appendLog("reset apps: all states set to install")
    }
}
