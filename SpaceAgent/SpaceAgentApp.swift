import SwiftUI

@main
struct SpaceAgentApp: App {
    @StateObject private var spaceMonitorObserver = SpaceMonitorObserver()
    @StateObject private var settings = SettingsModel()
    @Environment(\.openSettings) private var openSettings

    var body: some Scene {
        MenuBarExtra {
            Button("Settings") {
                NSApp.activate(ignoringOtherApps: true)
                openSettings()
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        } label: {
            // Combine prefix, icon, and number
            let prefixString = settings.prefixString
            let iconString = settings.currentIconString
            let spaceText = spaceMonitorObserver.currentSpace > 0 ? "\(spaceMonitorObserver.currentSpace)" : "?"

            if iconString.hasPrefix("sfsymbol:") {
                // Use SF Symbol with text
                HStack(spacing: 4) {
                    if !prefixString.isEmpty {
                        Text(prefixString)
                    }
                    let symbolName = iconString.replacingOccurrences(of: "sfsymbol:", with: "")
                    Image(systemName: symbolName)
                    Text(spaceText)
                }
            } else {
                // Combine prefix, emoji/text icon, and space number in single Text view
                let prefix = prefixString.isEmpty ? "" : "\(prefixString) "
                let icon = iconString.isEmpty ? "" : "\(iconString) "
                Text("\(prefix)\(icon)\(spaceText)")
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
            // Create SpaceMonitor on main thread so notifications work properly
            let spaceMonitor = SpaceMonitor()

            self.monitor = spaceMonitor
            self.monitor?.delegate = self
            self.currentSpace = spaceMonitor.getCurrentSpaceNumber()

            // Save to UserDefaults for App Intents
            UserDefaults.standard.set(self.currentSpace, forKey: "currentSpaceNumber")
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
        // Explicitly notify SwiftUI of the change
        objectWillChange.send()
        currentSpace = spaceNumber

        // Save to UserDefaults for App Intents
        UserDefaults.standard.set(spaceNumber, forKey: "currentSpaceNumber")

        // Trigger shortcut if enabled
        SettingsModel.triggerShortcut(withSpaceNumber: spaceNumber)
    }
}
