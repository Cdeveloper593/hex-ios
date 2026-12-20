import Foundation
import Observation

/// The full last transcript, kept in the app's own sandbox. It does not depend on
/// the App Group, so the app works the same whether or not widget sharing does.
struct SavedTranscript: Codable, Equatable {
    let text: String
    let savedAt: Date
}

@Observable
final class TranscriptStore {
    private(set) var last: SavedTranscript?
    /// `nil` until the first save in this session; then whether the widget got it.
    private(set) var lastSaveReachedWidget: Bool?
    /// Increments on each save; drives the success haptic.
    private(set) var saveCount = 0

    let sharing: SharedStore.Resolution? = SharedStore.resolution

    private let defaults: UserDefaults
    private static let defaultsKey = "hex.lastTranscript.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.last = defaults.data(forKey: Self.defaultsKey)
            .flatMap { try? JSONDecoder().decode(SavedTranscript.self, from: $0) }
    }

    func save(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let now = Date.now
        let saved = SavedTranscript(text: text, savedAt: now)
        if let data = try? JSONEncoder().encode(saved) {
            defaults.set(data, forKey: Self.defaultsKey)
        }
        last = saved

        // Snapshot to the App Group, then WidgetCenter reload (inside `write`).
        // Fails soft: without a shared container the widget keeps its empty state.
        lastSaveReachedWidget = SharedStore.write(TranscriptSnapshot(text: text, savedAt: now))
        saveCount += 1
    }

    func clear() {
        defaults.removeObject(forKey: Self.defaultsKey)
        last = nil
        lastSaveReachedWidget = nil
        SharedStore.clear()
    }
}

/// Build-time configuration read from Info.plist.
enum AppConfig {
    /// Optional link to the live Hex web app, set through the HEX_WEB_URL build
    /// setting. Empty by default, in which case the link is hidden.
    static let webURL: URL? = {
        guard
            let raw = Bundle.main.object(forInfoDictionaryKey: "HexWebURL") as? String,
            let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
            url.scheme == "https",
            url.host != nil
        else { return nil }
        return url
    }()
}
