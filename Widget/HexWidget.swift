import SwiftUI
import WidgetKit

@main
struct HexWidgetBundle: WidgetBundle {
    var body: some Widget {
        HexDictateWidget()
    }
}

/// Static on purpose: there is nothing for the user to configure. Tapping always
/// opens the record screen; the content is always the last transcript.
struct HexDictateWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.widgetKind, provider: HexTimelineProvider()) { entry in
            HexWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Dictate")
        .description("Opens Hex ready to dictate and shows your last transcript")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Previews, one per declared family, each with a saved and an empty entry

#Preview("Small", as: .systemSmall) {
    HexDictateWidget()
} timeline: {
    HexEntry.sample
    HexEntry.empty
}

#Preview("Medium", as: .systemMedium) {
    HexDictateWidget()
} timeline: {
    HexEntry.sample
    HexEntry.empty
}

#Preview("Lock Screen rectangular", as: .accessoryRectangular) {
    HexDictateWidget()
} timeline: {
    HexEntry.sample
    HexEntry.empty
}

#Preview("Lock Screen inline", as: .accessoryInline) {
    HexDictateWidget()
} timeline: {
    HexEntry.sample
    HexEntry.empty
}
