import SwiftUI

/// Placeholder record screen. Native recording is out of scope for this build;
/// the system keyboard's mic (Apple dictation) fills in, so the full
/// save → App Group snapshot → widget reload path can be exercised end to end.
struct RecordView: View {
    let store: TranscriptStore
    let router: AppRouter

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isEditorFocused: Bool

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .center, spacing: 16) {
                        Button {
                            isEditorFocused = true
                        } label: {
                            HexRecordMark(size: 64)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                        .accessibilityLabel("Start dictating")
                        .accessibilityHint("Opens the keyboard. Tap its mic key to dictate.")

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Use the keyboard mic")
                                .font(.headline)
                                .foregroundStyle(HexPalette.textPrimary)
                            Text("Native recording isn't in this build yet. Tap the mic key on the keyboard to dictate with Apple dictation.")
                                .font(.footnote)
                                .foregroundStyle(HexPalette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    editor

                    if let webURL = AppConfig.webURL {
                        Link(destination: webURL) {
                            Label("Open Hex on the web", systemImage: "safari")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(HexPalette.textPrimary)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(HexPalette.background.ignoresSafeArea())
            .navigationTitle("Dictate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.save(trimmed)
                        dismiss()
                    }
                    .disabled(trimmed.isEmpty)
                }
            }
        }
        // Arriving from the widget, Back Tap or Siri means "ready to dictate": bring
        // the keyboard up once the sheet has settled, so the mic key is one tap away.
        // This is as far as auto-start can go in this build. Apps can't start the
        // keyboard's dictation programmatically. Native recording, once it exists,
        // can start here on its own, since the app is in the foreground.
        .task {
            try? await Task.sleep(for: .milliseconds(350))
            isEditorFocused = true
        }
        // Triggered again while already open (say, a second Back Tap): refocus.
        .onChange(of: router.recordRequests) {
            isEditorFocused = true
        }
    }

    private var editor: some View {
        TextEditor(text: $text)
            .focused($isEditorFocused)
            .font(.body)
            .foregroundStyle(HexPalette.textPrimary)
            .scrollContentBackground(.hidden)
            .frame(minHeight: 200)
            .padding(12)
            .background(HexPalette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Your words appear here")
                        .font(.body)
                        .foregroundStyle(HexPalette.textMuted)
                        .padding(.horizontal, 17)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(HexPalette.hairline, lineWidth: 1)
            }
    }
}

#Preview("Record") {
    RecordView(
        store: TranscriptStore(defaults: UserDefaults(suiteName: "preview.record") ?? .standard),
        router: AppRouter()
    )
}
