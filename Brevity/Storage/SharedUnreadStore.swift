import Foundation

/// Tiny App-Group-backed store for the unread count + a small summary string,
/// written by the main app and read by the widget extension. UserDefaults is
/// the right tool here: WidgetKit reloads timelines on app launch via
/// `WidgetCenter.shared.reloadAllTimelines()`, and the widget reads via the
/// same suite name.
enum SharedUnreadStore {

    private static let suiteName = "group.com.atrium.brevity"

    private enum Key {
        static let unreadCount = "brevity.unreadCount"
        static let topSender = "brevity.topSender"
        static let topSubject = "brevity.topSubject"
        static let lastUpdated = "brevity.lastUpdated"
    }

    static func write(unreadCount: Int, topSender: String?, topSubject: String?) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.set(unreadCount, forKey: Key.unreadCount)
        defaults.set(topSender, forKey: Key.topSender)
        defaults.set(topSubject, forKey: Key.topSubject)
        defaults.set(Date(), forKey: Key.lastUpdated)
    }

    static func read() -> Snapshot {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return .empty
        }
        return Snapshot(
            unreadCount: defaults.integer(forKey: Key.unreadCount),
            topSender: defaults.string(forKey: Key.topSender),
            topSubject: defaults.string(forKey: Key.topSubject),
            lastUpdated: defaults.object(forKey: Key.lastUpdated) as? Date
        )
    }

    struct Snapshot: Sendable, Equatable {
        var unreadCount: Int
        var topSender: String?
        var topSubject: String?
        var lastUpdated: Date?

        static let empty = Snapshot(unreadCount: 0, topSender: nil, topSubject: nil, lastUpdated: nil)
    }
}
