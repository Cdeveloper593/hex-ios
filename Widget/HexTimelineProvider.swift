import Foundation
import WidgetKit

struct HexEntry: TimelineEntry {
    let date: Date
    /// `nil` when nothing has been dictated yet, or when this install cannot share
    /// an App Group with the app. Both render the same clean empty state.
    let snapshot: TranscriptSnapshot?
}

extension HexEntry {
    static let sample = HexEntry(date: .now, snapshot: .sample)
    static let empty = HexEntry(date: .now, snapshot: nil)
}

struct HexTimelineProvider: TimelineProvider {
    /// Static and synchronous: used for redacted rendering, must not touch disk.
    func placeholder(in context: Context) -> HexEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (HexEntry) -> Void) {
        if context.isPreview {
            completion(.sample)
        } else {
            completion(HexEntry(date: .now, snapshot: SharedStore.readSnapshot()))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HexEntry>) -> Void) {
        let now = Date.now

        guard let snapshot = SharedStore.readSnapshot() else {
            // Nothing to show. The app reloads us the moment it writes a snapshot;
            // this slow fallback only covers a reload that never arrived.
            let entry = HexEntry(date: now, snapshot: nil)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(6 * 60 * 60))))
            return
        }

        // The only thing that changes on its own is the time label:
        // "2:41 PM" → "Yesterday" → "Dec 18". Those changes happen at midnight,
        // so add one entry per upcoming midnight instead of polling.
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: now)
        let midnights = (1...2).compactMap { calendar.date(byAdding: .day, value: $0, to: startOfToday) }
        let entries = ([now] + midnights).map { HexEntry(date: $0, snapshot: snapshot) }

        // `.atEnd` asks again after the second midnight, at least a day away.
        // App writes trigger an immediate reload through WidgetCenter regardless.
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// Formats the saved time relative to the entry's date, not the wall clock,
/// so each timeline entry renders the label that is true at its moment.
enum SavedTimeLabel {
    static func text(for savedAt: Date, relativeTo now: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(savedAt, inSameDayAs: now) {
            return savedAt.formatted(date: .omitted, time: .shortened)
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(savedAt, inSameDayAs: yesterday) {
            return "Yesterday"
        }
        return savedAt.formatted(.dateTime.month(.abbreviated).day())
    }
}
