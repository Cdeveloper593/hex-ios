import AppIntents

/// The closest iOS gets to desktop Hex's hotkey. iOS gives third-party apps no way
/// to catch hardware volume presses, so this intent is what Back Tap, the Action
/// Button, a Control Center shortcut, Siri and Spotlight run instead.
///
/// It lives in the app target and opens the app, so `perform()` runs in the app
/// process and can route straight to the record screen.
struct DictateWithHexIntent: AppIntent {
    static let title: LocalizedStringResource = "Dictate with Hex"
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.openRecord()
        return .result()
    }
}

/// Registers the intent with the system as soon as the app has been launched once,
/// with no setup in the Shortcuts app needed for Siri and Spotlight.
struct HexShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: DictateWithHexIntent(),
            phrases: [
                "Dictate with \(.applicationName)",
                "Start dictating in \(.applicationName)",
                "New \(.applicationName) dictation"
            ],
            shortTitle: "Dictate with Hex",
            systemImageName: "mic.fill"
        )
    }
}
