import SwiftUI
import ServiceManagement

// MARK: - Settings Model

class SettingsModel: ObservableObject {
    @Published var selectedIconOption: IconOption
    @Published var customIconText: String
    @Published var prefixString: String
    @Published var openAtLogin: Bool
    @Published var pollingInterval: Double
    @Published var logLevel: LogLevel
    @Published var enableShortcutTrigger: Bool
    @Published var shortcutName: String

    enum IconOption: String, CaseIterable, Identifiable {
        case astronaut = "🧑‍🚀"
        case rocket = "🚀"
        case satellite = "🛰️"
        case sfSpace = "sfsymbol:space"
        case sfAlternatingCurrent = "sfsymbol:alternatingcurrent"
        case sfGlobe = "sfsymbol:globe.americas.fill"
        case sfMoonStars = "sfsymbol:moon.stars.fill"
        case sfStarSquare = "sfsymbol:star.square.on.square.fill"
        case none = ""
        case custom = "custom"

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .astronaut: return "Astronaut (default)"
            case .rocket: return "Rocket"
            case .satellite: return "Satellite"
            case .sfSpace: return "Space"
            case .sfAlternatingCurrent: return "Alternating Current"
            case .sfGlobe: return "Globe Americas"
            case .sfMoonStars: return "Moon & Stars"
            case .sfStarSquare: return "Star Square"
            case .none: return "None"
            case .custom: return "Custom"
            }
        }

        var symbolName: String? {
            switch self {
            case .sfSpace: return "space"
            case .sfAlternatingCurrent: return "alternatingcurrent"
            case .sfGlobe: return "globe.americas.fill"
            case .sfMoonStars: return "moon.stars.fill"
            case .sfStarSquare: return "star.square.on.square.fill"
            default: return nil
            }
        }

        var emoji: String? {
            switch self {
            case .astronaut: return "🧑‍🚀"
            case .rocket: return "🚀"
            case .satellite: return "🛰️"
            default: return nil
            }
        }

        func getIconString(customText: String = "") -> String {
            switch self {
            case .custom:
                return customText
            case .sfSpace, .sfAlternatingCurrent, .sfGlobe, .sfMoonStars, .sfStarSquare:
                // Return the rawValue (e.g., "sfsymbol:space") for AppDelegate to render
                return rawValue
            default:
                return rawValue
            }
        }
    }

    enum LogLevel: String, CaseIterable, Identifiable {
        case debug = "Debug"
        case info = "Info"
        case warning = "Warning"
        case error = "Error"

        var id: String { rawValue }

        var userDefaultsKey: String {
            rawValue.lowercased()
        }
    }

    private struct Keys {
        static let menuBarIcon = "menuBarIcon"
        static let customIconText = "customIconText"
        static let prefixString = "prefixString"
        static let openAtLogin = "openAtLogin"
        static let pollingInterval = "pollingInterval"
        static let logLevel = "logLevel"
        static let enableShortcutTrigger = "enableShortcutTrigger"
        static let shortcutName = "shortcutName"
    }

    static let defaultIconOption = IconOption.astronaut
    static let defaultCustomIconText = ""
    static let defaultPrefixString = ""
    static let defaultOpenAtLogin = false
    static let defaultPollingInterval: Double = 15.0
    static let defaultLogLevel = LogLevel.info
    static let defaultEnableShortcutTrigger = false
    static let defaultShortcutName = ""

    init() {
        let defaults = UserDefaults.standard

        // Load saved values
        let savedIcon = defaults.string(forKey: Keys.menuBarIcon) ?? Self.defaultIconOption.rawValue
        let savedCustomText = defaults.string(forKey: Keys.customIconText) ?? Self.defaultCustomIconText

        // Determine icon option and custom text using locals
        let initialIconOption: IconOption
        let initialCustomText: String
        if let matchedOption = IconOption.allCases.first(where: { $0.rawValue == savedIcon && $0 != .custom }) {
            initialIconOption = matchedOption
            initialCustomText = ""
        } else if savedIcon.isEmpty {
            initialIconOption = .none
            initialCustomText = ""
        } else {
            initialIconOption = .custom
            initialCustomText = savedIcon
        }

        // Apply explicitly saved custom text if appropriate
        let finalCustomText: String = (!savedCustomText.isEmpty && initialIconOption == .custom) ? savedCustomText : initialCustomText

        // Compute other values via locals
        let interval = defaults.double(forKey: Keys.pollingInterval)
        let initialPollingInterval = interval > 0 ? interval : Self.defaultPollingInterval

        let logLevelString = defaults.string(forKey: Keys.logLevel) ?? Self.defaultLogLevel.userDefaultsKey
        let initialLogLevel = LogLevel.allCases.first { $0.userDefaultsKey == logLevelString.lowercased() } ?? Self.defaultLogLevel

        let initialEnableShortcutTrigger = defaults.bool(forKey: Keys.enableShortcutTrigger)
        let initialShortcutName = defaults.string(forKey: Keys.shortcutName) ?? Self.defaultShortcutName
        let initialPrefixString = defaults.string(forKey: Keys.prefixString) ?? Self.defaultPrefixString

        // Check actual login item status from system, not just saved preference
        let actualLoginItemStatus = SMAppService.mainApp.status == .enabled
        let initialOpenAtLogin = actualLoginItemStatus

        // Assign to stored properties in a simple sequence
        self.selectedIconOption = initialIconOption
        self.customIconText = finalCustomText
        self.prefixString = initialPrefixString
        self.openAtLogin = initialOpenAtLogin
        self.pollingInterval = initialPollingInterval
        self.logLevel = initialLogLevel
        self.enableShortcutTrigger = initialEnableShortcutTrigger
        self.shortcutName = initialShortcutName

        // Sync UserDefaults with actual status
        if initialOpenAtLogin != defaults.bool(forKey: Keys.openAtLogin) {
            defaults.set(initialOpenAtLogin, forKey: Keys.openAtLogin)
        }
    }

    var currentIconString: String {
        selectedIconOption.getIconString(customText: customIconText)
    }

    func save() {
        let defaults = UserDefaults.standard

        // Save the actual icon string based on selection
        let iconToSave = currentIconString
        defaults.set(iconToSave, forKey: Keys.menuBarIcon)

        // Also save custom text separately for state restoration
        defaults.set(customIconText, forKey: Keys.customIconText)
        defaults.set(prefixString, forKey: Keys.prefixString)
        defaults.set(openAtLogin, forKey: Keys.openAtLogin)

        defaults.set(pollingInterval, forKey: Keys.pollingInterval)
        defaults.set(logLevel.userDefaultsKey, forKey: Keys.logLevel)
        defaults.set(enableShortcutTrigger, forKey: Keys.enableShortcutTrigger)
        defaults.set(shortcutName, forKey: Keys.shortcutName)

        NotificationCenter.default.post(name: NSNotification.Name("SettingsChanged"), object: nil)
    }

    func resetToDefaults() {
        selectedIconOption = Self.defaultIconOption
        customIconText = Self.defaultCustomIconText
        prefixString = Self.defaultPrefixString
        openAtLogin = Self.defaultOpenAtLogin
        pollingInterval = Self.defaultPollingInterval
        logLevel = Self.defaultLogLevel
        enableShortcutTrigger = Self.defaultEnableShortcutTrigger
        shortcutName = Self.defaultShortcutName
        save()
    }

    // MARK: - Static Helper Methods

    static func getMenuBarIcon() -> String {
        let defaults = UserDefaults.standard
        let icon = defaults.string(forKey: Keys.menuBarIcon) ?? defaultIconOption.rawValue
        return icon
    }

    static func getPollingInterval() -> Double {
        let defaults = UserDefaults.standard
        let interval = defaults.double(forKey: Keys.pollingInterval)
        return interval > 0 ? interval : defaultPollingInterval
    }

    static func getLogLevel() -> String {
        let defaults = UserDefaults.standard
        return defaults.string(forKey: Keys.logLevel) ?? defaultLogLevel.userDefaultsKey
    }

    static func isShortcutTriggerEnabled() -> Bool {
        return UserDefaults.standard.bool(forKey: Keys.enableShortcutTrigger)
    }

    static func getShortcutName() -> String {
        let defaults = UserDefaults.standard
        return defaults.string(forKey: Keys.shortcutName) ?? defaultShortcutName
    }

    static func triggerShortcut(withSpaceNumber spaceNumber: Int) {
        writeToDebugLog("triggerShortcut: called with space number \(spaceNumber)", level: .info)

        guard isShortcutTriggerEnabled() else {
            writeToDebugLog("triggerShortcut: trigger is disabled", level: .info)
            return
        }

        let shortcutName = getShortcutName()
        writeToDebugLog("triggerShortcut: shortcut name = '\(shortcutName)'", level: .info)

        guard !shortcutName.isEmpty else {
            writeToDebugLog("triggerShortcut: shortcut name is empty", level: .info)
            return
        }

        writeToDebugLog("triggerShortcut: Running shortcut via command line", level: .info)

        DispatchQueue.global(qos: .utility).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            process.arguments = ["run", shortcutName, "-i", String(spaceNumber)]

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                writeToDebugLog("triggerShortcut: Command executed successfully", level: .info)
            } catch {
                writeToDebugLog("triggerShortcut: Failed to run command: \(error.localizedDescription)", level: .error)
            }
        }
    }
}

// MARK: - Icon Picker Label View

struct IconPickerLabel: View {
    let option: SettingsModel.IconOption

    var body: some View {
        HStack(spacing: 8) {
            // Show icon preview
            if let emoji = option.emoji {
                Text(emoji)
                    .font(.system(size: 14))
            } else if let symbolName = option.symbolName {
                Image(systemName: symbolName)
                    .font(.system(size: 12))
                    .frame(width: 16, alignment: .center)
            } else if option == .none {
                Text("—")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .frame(width: 16, alignment: .center)
            } else if option == .custom {
                Image(systemName: "textformat")
                    .font(.system(size: 12))
                    .frame(width: 16, alignment: .center)
            }

            Text(option.displayName)
        }
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @ObservedObject var settings: SettingsModel

    var body: some View {
        TabView {
            Tab("General", systemImage: "gear") {
                GeneralTab(settings: settings)
            }
            Tab("ShortCuts", systemImage: "bolt") {
                ShortcutsTab(settings: settings)
            }
            Tab("Dev", systemImage: "wrench.adjustable") {
                DevTab(settings: settings)
            }
        }
        .frame(maxWidth: 500, minHeight: 400)
//        .toolbar(removing: .title)
    }
}

// MARK: - General Tab

struct GeneralTab: View {
    @ObservedObject var settings: SettingsModel

    var body: some View {
        Form {
            Section {
                Toggle("Open at Login", isOn: $settings.openAtLogin)
                    .onChange(of: settings.openAtLogin) { _, newValue in
                        setLoginItemEnabled(newValue)
                        settings.save()
                    }
            }

            Section {
                TextField("Prefix Text:", text: $settings.prefixString)
                    .onChange(of: settings.prefixString) { _, _ in
                        settings.save()
                    }

                Picker("Menu Bar Icon:", selection: $settings.selectedIconOption) {
                    ForEach(SettingsModel.IconOption.allCases) { option in
                        IconPickerLabel(option: option).tag(option)
                    }
                }
                .onChange(of: settings.selectedIconOption) { _, _ in
                    settings.save()
                }

                // Show custom text field only when "custom" is selected
                if settings.selectedIconOption == .custom {
                    TextField("Custom Icon:", text: $settings.customIconText)
                        .onChange(of: settings.customIconText) { _, _ in
                            settings.save()
                        }
                }
            } footer: {
                Text("Format: [prefix] [icon] [space number]")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section {
                HStack {
                    Spacer()
                    Button("Reset to Defaults") {
                        resetToDefaults()
                    }
                    Spacer()
                }
            }
        }
        .formStyle(.grouped)
    }

    private func resetToDefaults() {
        let alert = NSAlert()
        alert.messageText = "Reset to Defaults?"
        alert.informativeText = "This will reset all settings to their default values."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")

        if alert.runModal() == .alertFirstButtonReturn {
            settings.resetToDefaults()
        }
    }

    private func setLoginItemEnabled(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status == .enabled {
                    writeToDebugLog("Login item already enabled", level: .info)
                } else {
                    try SMAppService.mainApp.register()
                    writeToDebugLog("Login item enabled successfully", level: .info)
                }
            } else {
                try SMAppService.mainApp.unregister()
                writeToDebugLog("Login item disabled successfully", level: .info)
            }
        } catch {
            writeToDebugLog("Failed to update login item status: \(error.localizedDescription)", level: .error)
        }
    }
}

// MARK: - Shortcuts Tab

struct ShortcutsTab: View {
    @ObservedObject var settings: SettingsModel

    var body: some View {
        Form {
            Section {
                Button("Download Shortcut Template") {
                    if let url = URL(string: "https://www.icloud.com/shortcuts/2ddcd055212b44ca8858fee03c6edbaa") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)
            } header: {
                Text("Shortcut Template")
            } footer: {
                Text("This will open the OnSpaceChange shortcut template in your browser. Click 'Add Shortcut' to install it, then enter 'OnSpaceChange' in the field below.")
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                Toggle("Trigger Shortcut on Space Change", isOn: $settings.enableShortcutTrigger)
                    .onChange(of: settings.enableShortcutTrigger) { _, _ in
                        settings.save()
                    }

                TextField("Shortcut Name:", text: $settings.shortcutName)
                    .disabled(!settings.enableShortcutTrigger)
                    .onChange(of: settings.shortcutName) { _, _ in
                        settings.save()
                    }
            } footer: {
                Text("Name of the shortcut to run when switching spaces")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Dev Tab

struct DevTab: View {
    @ObservedObject var settings: SettingsModel

    var body: some View {
        Form {
            Section {
                HStack {
                    Text("Polling Interval:")
                    Slider(value: $settings.pollingInterval, in: 5...60, step: 1)
                        .onChange(of: settings.pollingInterval) { _, _ in
                            settings.save()
                        }
                    Text("\(Int(settings.pollingInterval)) sec")
                        .monospacedDigit()
                        .frame(width: 50, alignment: .trailing)
                }

                Picker("Log Level:", selection: $settings.logLevel) {
                    ForEach(SettingsModel.LogLevel.allCases) { level in
                        Text(level.rawValue).tag(level)
                    }
                }
                .onChange(of: settings.logLevel) { _, _ in
                    settings.save()
                }
            } footer: {
                Text("Minimum log level for /tmp/spaceagent_debug.log")
            }

            Section {
                HStack {
                    Spacer()
                    Button("View Logs") {
                        viewLogs()
                    }
                    Spacer()
                }
            }

            Section {
                VStack(spacing: 4) {
                    Text("Space Agent 1.0")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    Text("A menu bar app that monitors macOS virtual space changes and displays the current space number.")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .formStyle(.grouped)
    }

    private func viewLogs() {
        let logPath = "/tmp/spaceagent_debug.log"
        if FileManager.default.fileExists(atPath: logPath) {
            let logURL = URL(fileURLWithPath: logPath)
            NSWorkspace.shared.open(logURL)
        } else {
            let alert = NSAlert()
            alert.messageText = "No Log File Found"
            alert.informativeText = "The log file at \(logPath) does not exist yet."
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
}

// MARK: - Preview

#Preview("Settings View") {
    SettingsView(settings: SettingsModel())
}

#Preview("Settings View - Dark Mode") {
    SettingsView(settings: SettingsModel())
        .preferredColorScheme(.dark)
}

#Preview("General Tab") {
    GeneralTab(settings: SettingsModel())
}

#Preview("Shortcuts Tab") {
    let settings = SettingsModel()
    settings.enableShortcutTrigger = true
    settings.shortcutName = "MyShortcut"
    return ShortcutsTab(settings: settings)
}

#Preview("Dev Tab") {
    DevTab(settings: SettingsModel())
}
