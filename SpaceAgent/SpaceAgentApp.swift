import SwiftUI

@main
struct SpaceAgentApp: App {
    @StateObject private var spaceMonitorObserver = SpaceMonitorObserver()
    @StateObject private var settings = SettingsModel()

    var body: some Scene {
        MenuBarExtra {
            SettingsLink {
                Text("Settings")
            }
            .keyboardShortcut(",", modifiers: .command)

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        } label: {
            HStack(spacing: 4) {
                // Show icon based on settings
                getIconView()

                // Show space number or "?"
                Text(spaceMonitorObserver.currentSpace > 0 ? "\(spaceMonitorObserver.currentSpace)" : "?")
            }
        }

        Settings {
            SettingsView(settings: settings)
        }
        .windowStyle(.hiddenTitleBar)
    }

    @ViewBuilder
    private func getIconView() -> some View {
        let iconString = settings.currentIconString

        if iconString.hasPrefix("sfsymbol:") {
            let symbolName = iconString.replacingOccurrences(of: "sfsymbol:", with: "")
            Image(systemName: symbolName)
        } else if !iconString.isEmpty {
            Text(iconString)
        } else {
            EmptyView()
        }
    }
}

// Observable wrapper for SpaceMonitor
@MainActor
class SpaceMonitorObserver: ObservableObject {
    @Published var currentSpace: Int = 0
    private var monitor: SpaceMonitor?

    init() {
        // Delay initialization to prevent hanging
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            DispatchQueue.global(qos: .userInitiated).async {
                let spaceMonitor = SpaceMonitor()

                DispatchQueue.main.async {
                    self.monitor = spaceMonitor
                    self.monitor?.delegate = self
                    self.currentSpace = spaceMonitor.getCurrentSpaceNumber()

                    // Save to UserDefaults for App Intents
                    UserDefaults.standard.set(self.currentSpace, forKey: "currentSpaceNumber")
                }
            }
        }

        // Listen for settings changes to trigger UI updates
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("SettingsChanged"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.objectWillChange.send()
        }
    }
}

@MainActor extension SpaceMonitorObserver: SpaceMonitorDelegate {
    func spaceDidChange(to spaceNumber: Int, from previousSpace: Int) {
        writeToDebugLog("=== Space changed: \(previousSpace) -> \(spaceNumber) ===", level: .info)

        currentSpace = spaceNumber

        // Save to UserDefaults for App Intents
        UserDefaults.standard.set(spaceNumber, forKey: "currentSpaceNumber")

        // Trigger shortcut if enabled
        SettingsModel.triggerShortcut(withSpaceNumber: spaceNumber)
    }
}
