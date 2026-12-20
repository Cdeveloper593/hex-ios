import SwiftUI
import WidgetKit

struct HexWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: HexEntry

    var body: some View {
        content
            // One destination for every family: the host app's record screen.
            .widgetURL(HexLink.record)
            .containerBackground(for: .widget) {
                switch family {
                case .accessoryInline, .accessoryRectangular:
                    Color.clear
                default:
                    HexPalette.widgetBackground
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        let ink = WidgetInk(renderingMode: renderingMode)
        switch family {
        case .accessoryInline:
            InlineWidgetView()
        case .accessoryRectangular:
            RectangularWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry, ink: ink)
        default:
            SmallWidgetView(entry: entry, ink: ink)
        }
    }
}

/// Full color uses the graphite ramp. Accented (tinted Home Screen) and vibrant
/// (Lock Screen, StandBy at night) keep only opacity, so hierarchy has to come from
/// hierarchical styles rather than three opaque greys that would all tint the same.
struct WidgetInk {
    let isFullColor: Bool

    init(renderingMode: WidgetRenderingMode) {
        isFullColor = renderingMode == .fullColor
    }

    var primary: AnyShapeStyle {
        isFullColor ? AnyShapeStyle(HexPalette.textPrimary) : AnyShapeStyle(HierarchicalShapeStyle.primary)
    }

    var secondary: AnyShapeStyle {
        isFullColor ? AnyShapeStyle(HexPalette.textSecondary) : AnyShapeStyle(HierarchicalShapeStyle.secondary)
    }

    var muted: AnyShapeStyle {
        isFullColor ? AnyShapeStyle(HexPalette.textMuted) : AnyShapeStyle(HierarchicalShapeStyle.tertiary)
    }

    var markStyle: HexRecordMark.Style {
        isFullColor ? .filled : .outline
    }
}

/// The mark is the accent group: in tinted mode it takes the user's tint,
/// everything else stays in the default group.
private struct WidgetRecordMark: View {
    let size: CGFloat
    let ink: WidgetInk

    var body: some View {
        HexRecordMark(size: size, style: ink.markStyle)
            .widgetAccentable()
    }
}

// MARK: - Home Screen

struct SmallWidgetView: View {
    let entry: HexEntry
    let ink: WidgetInk

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                WidgetRecordMark(size: 36, ink: ink)
                Spacer(minLength: 0)
                if let snapshot = entry.snapshot {
                    Text(SavedTimeLabel.text(for: snapshot.savedAt, relativeTo: entry.date))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(ink.muted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if let snapshot = entry.snapshot {
                Text(snapshot.snippet)
                    .font(.footnote)
                    .foregroundStyle(ink.primary)
                    .lineLimit(3)
                    .privacySensitive()
                Text("Tap to dictate")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(ink.secondary)
                    .padding(.top, 4)
            } else {
                Text("Tap to dictate")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink.primary)
                Text("Your last transcript will show here")
                    .font(.caption2)
                    .foregroundStyle(ink.muted)
                    .lineLimit(2)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct MediumWidgetView: View {
    let entry: HexEntry
    let ink: WidgetInk

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                WidgetRecordMark(size: 52, ink: ink)
                Spacer(minLength: 8)
                Text("Tap to dictate")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ink.primary)
                    .lineLimit(2)
            }
            .frame(width: 96, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .topLeading)

            VStack(alignment: .leading, spacing: 4) {
                if let snapshot = entry.snapshot {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("Last transcript")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(ink.secondary)
                        Spacer(minLength: 0)
                        Text(SavedTimeLabel.text(for: snapshot.savedAt, relativeTo: entry.date))
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(ink.muted)
                            .lineLimit(1)
                    }
                    Text(snapshot.snippet)
                        .font(.subheadline)
                        .foregroundStyle(ink.primary)
                        .lineLimit(4)
                        .privacySensitive()
                } else {
                    Text("No transcript yet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ink.primary)
                    Text("Your last transcript will show here")
                        .font(.caption)
                        .foregroundStyle(ink.muted)
                        .lineLimit(3)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

// MARK: - Lock Screen

/// Always monochrome. Hierarchical styles only, the mark as an outline.
struct RectangularWidgetView: View {
    let entry: HexEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                HexRecordMark(size: 18, style: .outline)
                Text("Tap to dictate")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .widgetAccentable()

            if let snapshot = entry.snapshot {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(SavedTimeLabel.text(for: snapshot.savedAt, relativeTo: entry.date))
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    // Redacted on a locked device when the system asks for it.
                    Text(snapshot.snippet)
                        .font(.caption)
                        .lineLimit(2)
                        .privacySensitive()
                }
            } else {
                Text("Your last transcript will show here")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One line above the clock: mic plus the action. The transcript is left out on
/// purpose; there is no room, and it would sit on an always-visible line.
struct InlineWidgetView: View {
    var body: some View {
        Label("Tap to dictate", systemImage: "mic.fill")
    }
}
