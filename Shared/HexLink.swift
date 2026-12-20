import Foundation

/// Deep links into the host app. The scheme is registered in App/Info.plist
/// (CFBundleURLTypes); keep the two in sync.
enum HexLink {
    static let scheme = "hexdictate"

    enum Route: Equatable {
        case record
    }

    /// Opens the host app on the record screen. Every widget family uses it.
    /// `widgetURL` takes an optional, so no unwrap is needed at the call site.
    static let record: URL? = {
        var components = URLComponents()
        components.scheme = scheme
        components.host = "record"
        return components.url
    }()

    static func route(for url: URL) -> Route? {
        guard
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            components.scheme?.lowercased() == scheme
        else { return nil }

        switch components.host?.lowercased() {
        case "record":
            return .record
        default:
            return nil
        }
    }
}
