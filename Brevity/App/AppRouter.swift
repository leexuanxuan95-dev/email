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

    /// Screenshot-script convenience: forces the paywall open on next render
    /// (only honored with --review-mode). Read once and reset.
    var screenshotForcesPaywall: Bool = false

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

        // Optional launch-arg fast-path for screenshot scripting in CI.
        // `--start-tab=inbox|search|settings` jumps straight into that tab
        // (only honored if --review-mode is also set, so production users
        // can't bypass onboarding by re-launching the app).
        let args = CommandLine.arguments
        if args.contains("--review-mode") {
            if args.contains("--start-tab=search") {
                self.selectedTab = .search
            } else if args.contains("--start-tab=settings") {
                self.selectedTab = .settings
            }
            if args.contains("--show-paywall") {
                self.selectedTab = .settings
                self.screenshotForcesPaywall = true
            }
        }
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
