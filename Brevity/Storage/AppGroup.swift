import Foundation

/// Centralized accessors for the App Group container so app, widget, and watch
/// extension agree on file paths.
enum AppGroup {
    static let identifier = "group.com.atrium.brevity"

    /// Resolves the App Group container URL. Falls back to the per-app Caches
    /// directory if the entitlement is absent (e.g. unit tests running outside
    /// the host app), so the rest of the code never has to handle a nil URL.
    static var containerURL: URL {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
            return url
        }
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BrevityAppGroupFallback", isDirectory: true)
    }

    static var mailBodiesDirectory: URL {
        let url = containerURL.appendingPathComponent("Mail", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static var outboxDirectory: URL {
        let url = containerURL.appendingPathComponent("Outbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func bodyURL(accountID: UUID, messageID: String) -> URL {
        let safe = messageID
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: "<", with: "")
            .replacingOccurrences(of: ">", with: "")
        let dir = mailBodiesDirectory.appendingPathComponent(accountID.uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("\(safe).eml")
    }
}
