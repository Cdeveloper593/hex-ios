import Foundation
import WidgetKit

/// The one file the app writes and the widget reads, inside the App Group container.
///
/// Free sideloading changes the App Group identifier. SideStore and AltStore re-sign
/// with the user's own team and append the team ID, so `group.app.hexdictate.Hex`
/// arrives as `group.app.hexdictate.Hex.ABCDE12345`. A hardcoded identifier would
/// silently miss it. So the group is resolved at runtime from what this install was
/// actually signed with, and every path degrades to "no sharing" instead of crashing:
/// the widget then shows its empty state and its tap still opens the record screen.
enum SharedStore {
    static let widgetKind = "HexDictateWidget"
    static let snapshotFileName = "last-transcript.json"

    struct Resolution: Equatable {
        let groupID: String
        let containerURL: URL

        var snapshotURL: URL {
            containerURL.appendingPathComponent(SharedStore.snapshotFileName, isDirectory: false)
        }
    }

    /// Resolved once per process. `nil` means no App Group is usable in this install.
    static let resolution: Resolution? = resolve()

    static var isSharingAvailable: Bool { resolution != nil }

    // MARK: Read and write

    static func readSnapshot() -> TranscriptSnapshot? {
        guard
            let url = resolution?.snapshotURL,
            let data = try? Data(contentsOf: url),
            let snapshot = try? JSONDecoder().decode(TranscriptSnapshot.self, from: data),
            snapshot.isUsable
        else { return nil }
        return snapshot
    }

    /// Returns `true` only when the widget will be able to see the snapshot.
    @discardableResult
    static func write(_ snapshot: TranscriptSnapshot) -> Bool {
        guard let url = resolution?.snapshotURL else { return false }
        do {
            let data = try JSONEncoder().encode(snapshot)
            // Readable after first unlock, so the Lock Screen widget can render it.
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            return false
        }
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        return true
    }

    static func clear() {
        if let url = resolution?.snapshotURL {
            try? FileManager.default.removeItem(at: url)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
    }

    // MARK: Resolution

    static func resolve(bundle: Bundle = .main, fileManager: FileManager = .default) -> Resolution? {
        for groupID in candidateGroupIDs(bundle: bundle) {
            // On iOS this returns nil when the process is not entitled to the group.
            if let url = fileManager.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
                return Resolution(groupID: groupID, containerURL: url)
            }
        }
        return nil
    }

    /// Most specific first. Duplicates are removed, order is kept.
    static func candidateGroupIDs(bundle: Bundle) -> [String] {
        let declared = infoString("HexAppGroup", in: bundle)
        let host = hostAppBundle(for: bundle)

        // Groups the installer says it signed us with. AltStore-family re-signers write
        // the final IDs to ALTAppGroups; the embedded profile lists them as well.
        let signedGroups = infoStrings("ALTAppGroups", in: bundle)
            + infoStrings("ALTAppGroups", in: host)
            + ProvisioningProfile.appGroups(in: bundle)

        var candidates: [String] = []
        if let declared {
            candidates += signedGroups.filter { $0.hasPrefix(declared) }
            candidates.append(declared)
            if let derived = derivedGroupID(declared: declared, host: host) {
                candidates.append(derived)
            }
        }
        candidates += signedGroups

        var seen = Set<String>()
        return candidates.filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// If the host app's bundle ID gained a suffix during re-signing
    /// (`app.hexdictate.Hex` → `app.hexdictate.Hex.ABCDE12345`), the group most likely
    /// gained the same one.
    static func derivedGroupID(declared: String, host: Bundle) -> String? {
        guard
            let base = infoString("HexBaseBundleID", in: host),
            let actual = host.bundleIdentifier,
            actual.count > base.count,
            actual.hasPrefix(base + ".")
        else { return nil }
        return declared + String(actual.dropFirst(base.count))
    }

    /// From inside the widget extension, `Bundle.main` is the .appex. The host app
    /// bundle sits two levels up: Hex.app/PlugIns/HexWidget.appex.
    static func hostAppBundle(for bundle: Bundle) -> Bundle {
        guard bundle.bundleURL.pathExtension == "appex" else { return bundle }
        let appURL = bundle.bundleURL
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return Bundle(url: appURL) ?? bundle
    }

    private static func infoString(_ key: String, in bundle: Bundle) -> String? {
        guard let value = bundle.object(forInfoDictionaryKey: key) as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        // An unexpanded build setting means the plist was not processed; ignore it.
        return trimmed.isEmpty || trimmed.hasPrefix("$(") ? nil : trimmed
    }

    private static func infoStrings(_ key: String, in bundle: Bundle) -> [String] {
        (bundle.object(forInfoDictionaryKey: key) as? [String]) ?? []
    }
}

/// Reads the App Group list out of the provisioning profile the installer embedded.
/// Missing or unreadable profile (Simulator, App Store builds) just means no candidates.
enum ProvisioningProfile {
    static func appGroups(in bundle: Bundle) -> [String] {
        guard
            let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
            let data = try? Data(contentsOf: url),
            let plist = propertyList(in: data),
            let entitlements = plist["Entitlements"] as? [String: Any],
            let groups = entitlements["com.apple.security.application-groups"] as? [String]
        else { return [] }
        return groups.filter { !$0.contains("*") }
    }

    /// The profile is a CMS envelope around an XML plist; slice out the plist.
    private static func propertyList(in data: Data) -> [String: Any]? {
        guard
            let start = data.range(of: Data("<?xml".utf8)),
            let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }
        let slice = data.subdata(in: start.lowerBound..<end.upperBound)
        return (try? PropertyListSerialization.propertyList(from: slice, options: [], format: nil)) as? [String: Any]
    }
}
