import SwiftUI

@main
struct HexApp: App {
    @State private var store = TranscriptStore()
    @State private var router = AppRouter.shared

    var body: some Scene {
        WindowGroup {
            HomeView(store: store, router: router)
                .tint(HexPalette.textPrimary)
        }
    }
}
