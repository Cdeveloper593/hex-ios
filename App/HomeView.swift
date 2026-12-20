import SwiftUI

struct HomeView: View {
    let store: TranscriptStore
    @Bindable var router: AppRouter

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    LastTranscriptSection(saved: store.last)
                    WidgetStatusSection(
                        sharing: store.sharing,
                        lastSaveReachedWidget: store.lastSaveReachedWidget
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(HexPalette.background.ignoresSafeArea())
            .navigationTitle("Hex")
            .toolbar {
                if store.last != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("Clear last transcript", systemImage: "trash", role: .destructive) {
                                store.clear()
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .accessibilityLabel("More")
                        }
                    }
                }
            }
            // Thumb-reach record control on a translucent bar; content scrolls under it.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                RecordBar { router.openRecord() }
            }
        }
        // Opened by the Dictate button, the widget's deep link, or the
        // "Dictate with Hex" App Intent (Back Tap, Action Button, Siri).
        .sheet(isPresented: $router.isRecording) {
            RecordView(store: store, router: router)
        }
        .onOpenURL { url in
            if HexLink.route(for: url) == .record {
                router.openRecord()
            }
        }
        .sensoryFeedback(.success, trigger: store.saveCount)
    }
}

// MARK: - Sections

private struct LastTranscriptSection: View {
    let saved: SavedTranscript?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Last transcript")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(HexPalette.textSecondary)
                Spacer()
                if let saved {
                    Text(saved.savedAt, format: .dateTime.month(.abbreviated).day().hour().minute())
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(HexPalette.textMuted)
                }
            }

            Group {
                if let saved {
                    Text(saved.text)
                        .font(.body)
                        .foregroundStyle(HexPalette.textPrimary)
                        .lineLimit(8)
                        .textSelection(.enabled)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Nothing dictated yet")
                            .font(.body.weight(.medium))
                            .foregroundStyle(HexPalette.textPrimary)
                        Text("Tap Dictate below, or the Hex widget, to start")
                            .font(.subheadline)
                            .foregroundStyle(HexPalette.textSecondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(HexPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(HexPalette.hairline, lineWidth: 1)
            }
        }
    }
}

private struct WidgetStatusSection: View {
    let sharing: SharedStore.Resolution?
    let lastSaveReachedWidget: Bool?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Widget")
                .font(.footnote.weight(.medium))
                .foregroundStyle(HexPalette.textSecondary)

            VStack(alignment: .leading, spacing: 0) {
                row(title: "Sharing", value: sharing == nil ? "Off" : "On")
                divider
                VStack(alignment: .leading, spacing: 6) {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(HexPalette.textSecondary)
                    if let sharing {
                        // Shown for sideload debugging: the group this install really got.
                        Text(sharing.groupID)
                            .font(.caption.monospaced())
                            .foregroundStyle(HexPalette.textMuted)
                            .textSelection(.enabled)
                    }
                }
                .padding(.vertical, 12)
                divider
                Text("To add it, touch and hold the Home Screen, tap Edit, then Add Widget, and search for Hex")
                    .font(.subheadline)
                    .foregroundStyle(HexPalette.textSecondary)
                    .padding(.vertical, 12)
            }
            .padding(.horizontal, 16)
            .background(HexPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(HexPalette.hairline, lineWidth: 1)
            }
        }
    }

    private var detail: String {
        switch (sharing, lastSaveReachedWidget) {
        case (nil, _):
            return "This install can't share data with the widget, so it shows Tap to dictate only. Tapping it still opens the record screen."
        case (_, false?):
            return "The last save stayed on this iPhone. The widget may still show an older transcript."
        default:
            return "The widget shows a short snippet of your last transcript and the time you saved it."
        }
    }

    private func row(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(HexPalette.textPrimary)
            Spacer()
            Text(value)
                .foregroundStyle(HexPalette.textSecondary)
        }
        .font(.body)
        .frame(minHeight: 44)
    }

    private var divider: some View {
        Rectangle()
            .fill(HexPalette.hairline)
            .frame(height: 1)
    }
}

// MARK: - Record control

private struct RecordBar: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HexRecordMark(size: 76)
                Text("Dictate")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(HexPalette.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleButtonStyle())
        .accessibilityLabel("Dictate")
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.bar)
    }
}

/// Feedback on press, not release. Critically damped, no overshoot; with Reduce
/// Motion on, a dim replaces the scale.
struct PressScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.6 : 1)
            .animation(.spring(duration: 0.3, bounce: 0), value: configuration.isPressed)
    }
}

#Preview("Home, empty") {
    HomeView(
        store: TranscriptStore(defaults: UserDefaults(suiteName: "preview.empty") ?? .standard),
        router: AppRouter()
    )
}
