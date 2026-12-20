import Foundation
import Observation

/// Where the app should be. One shared instance so the App Intent (Back Tap,
/// Action Button, Siri, Spotlight), widget deep links and the UI all agree.
@Observable
final class AppRouter {
    static let shared = AppRouter()

    var isRecording = false

    /// Bumps on every request to record, including when the record screen is
    /// already up, so the screen can bring the keyboard back.
    private(set) var recordRequests = 0

    func openRecord() {
        isRecording = true
        recordRequests += 1
    }
}
