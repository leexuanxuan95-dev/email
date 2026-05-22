import SwiftUI
import Observation

/// Top-level navigation state. `hasOnboarded` is persisted so first-launch
/// shows the welcome screen exactly once. Tab selection drives the bottom
/// TabView; `--review-mode` jumps straight past onboarding.
@MainActor
@Observable
final class AppRouter {

    enum Tab: Hashable, CaseIterable {
        case inbox, search, settings

        var label: String {
            switch self {
            case .inbox: "Inbox"
            case .search: "Search"
            case .settings: "Settings"
            }
        }

        var icon: String {
            switch self {
            case .inbox: "tray.full"
            case .search: "magnifyingglass"
            case .settings: "gearshape"
            }
        }
    }

    /// Routes the legacy `.go(_:)` API used in Phase-1 placeholders to the
    /// equivalent tab so existing callers keep compiling. Kept private so new
    /// code is steered toward `selectedTab` directly.
    enum Destination: Hashable {
        case onboarding, inbox, settings
    }

    var hasOnboarded: Bool {
        didSet { UserDefaults.standard.set(hasOnboarded, forKey: Self.onboardedKey) }
    }

    var selectedTab: Tab = .inbox

    init() {
        // Persisted onboarding flag. Review mode is checked by RootView at
        // render time (without persisting) so a TestFlight build that App
        // Review launches with --review-mode doesn't permanently flip the
        // first-launch flag for the next user.
        self.hasOnboarded = UserDefaults.standard.bool(forKey: Self.onboardedKey)
    }

    func go(_ destination: Destination) {
        switch destination {
        case .onboarding: hasOnboarded = false
        case .inbox:
            hasOnboarded = true
            selectedTab = .inbox
        case .settings:
            hasOnboarded = true
            selectedTab = .settings
        }
    }

    private static let onboardedKey = "brevity.hasOnboarded"
}
