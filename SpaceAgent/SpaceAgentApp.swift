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
            // Combine icon and number into a single Text view for better menu bar rendering
            let iconString = settings.currentIconString
            let spaceText = spaceMonitorObserver.currentSpace > 0 ? "\(spaceMonitorObserver.currentSpace)" : "?"

            if iconString.hasPrefix("sfsymbol:") {
                // Use SF Symbol with text
                HStack(spacing: 4) {
                    let symbolName = iconString.replacingOccurrences(of: "sfsymbol:", with: "")
                    Image(systemName: symbolName)
                    Text(spaceText)
                }
            } else {
                // Combine emoji/text icon with space number in single Text view
                Text(iconString.isEmpty ? spaceText : "\(iconString) \(spaceText)")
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

        // Debug logging
        let _ = writeToDebugLog("getIconView: iconString = '\(iconString)'", level: .info)

        if iconString.hasPrefix("sfsymbol:") {
            let symbolName = iconString.replacingOccurrences(of: "sfsymbol:", with: "")
            let _ = writeToDebugLog("getIconView: Using SF Symbol '\(symbolName)'", level: .info)
            Image(systemName: symbolName)
        } else if !iconString.isEmpty {
            let _ = writeToDebugLog("getIconView: Using text icon '\(iconString)'", level: .info)
            Text(iconString)
        } else {
            let _ = writeToDebugLog("getIconView: Icon string is empty, using EmptyView", level: .info)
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
        writeToDebugLog("SpaceMonitorObserver.init() called", level: .info)

        // Delay initialization to prevent hanging
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            writeToDebugLog("Creating SpaceMonitor...", level: .info)
            // Create SpaceMonitor on main thread so notifications work properly
            let spaceMonitor = SpaceMonitor()

            self.monitor = spaceMonitor
            self.monitor?.delegate = self
            self.currentSpace = spaceMonitor.getCurrentSpaceNumber()

            writeToDebugLog("Initial currentSpace set to: \(self.currentSpace)", level: .info)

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
        writeToDebugLog("=== SpaceMonitorObserver.spaceDidChange: \(previousSpace) -> \(spaceNumber) ===", level: .info)
        writeToDebugLog("Before update: currentSpace = \(currentSpace)", level: .info)

        // Explicitly notify SwiftUI of the change
        objectWillChange.send()
        currentSpace = spaceNumber

        writeToDebugLog("After update: currentSpace = \(currentSpace)", level: .info)

        // Save to UserDefaults for App Intents
        UserDefaults.standard.set(spaceNumber, forKey: "currentSpaceNumber")

        // Trigger shortcut if enabled
        SettingsModel.triggerShortcut(withSpaceNumber: spaceNumber)
    }
}
