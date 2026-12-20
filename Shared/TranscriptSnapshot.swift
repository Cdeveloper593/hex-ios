import Foundation

/// What the widget knows about the last dictation.
///
/// Kept deliberately small and pre-formatted: the widget only ever sees a trimmed
/// snippet and a timestamp, never the full transcript. The host app keeps the full
/// text in its own sandbox.
struct TranscriptSnapshot: Codable, Equatable {
    /// Bump when the shape changes. Widget timelines survive app updates, so the
    /// reader drops anything it does not recognise instead of guessing.
    static let currentVersion = 1
    static let snippetLimit = 160

    let version: Int
    let snippet: String
    let savedAt: Date

    init(text: String, savedAt: Date = .now) {
        self.version = Self.currentVersion
        self.snippet = Self.makeSnippet(from: text)
        self.savedAt = savedAt
    }

    var isUsable: Bool {
        version == Self.currentVersion && !snippet.isEmpty
    }

    /// Collapses whitespace and cuts at a word boundary so the widget never has to.
    static func makeSnippet(from text: String) -> String {
        let collapsed = text
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        guard collapsed.count > snippetLimit else { return collapsed }

        let cut = collapsed.prefix(snippetLimit)
        if let lastSpace = cut.lastIndex(of: " ") {
            return String(cut[..<lastSpace]) + "…"
        }
        return String(cut) + "…"
    }
}

extension TranscriptSnapshot {
    /// Static sample for previews, the widget gallery and redacted placeholders.
    /// Never read from disk.
    static let sample = TranscriptSnapshot(
        text: "Move the design review to Thursday at ten, and send Priya the updated deck before lunch so she can check the numbers",
        savedAt: Date.now.addingTimeInterval(-42 * 60)
    )
}
