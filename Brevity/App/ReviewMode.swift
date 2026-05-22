import Foundation

/// `--review-mode` launch argument. When present, the app loads a deterministic
/// in-memory demo account (12 emails covering all 7 categories, 2 tracker mails,
/// 1 ICS invite, 1 oversized HTML mail) so App Review can exercise every feature
/// without requiring a live mail account.
///
/// Activated only by command-line argument — never by any user-facing setting —
/// so a user cannot accidentally enter review mode in a TestFlight or App Store
/// build.
@MainActor
final class ReviewMode {
    static let shared = ReviewMode()

    private(set) var isActive: Bool = false

    private init() {}

    func activateIfRequested(arguments: [String]) {
        if arguments.contains("--review-mode") {
            isActive = true
        }
    }

    #if DEBUG
    /// Test-only reset hook. Compiled out of Release builds so production code
    /// cannot accidentally deactivate review mode mid-session.
    func resetForTesting() {
        isActive = false
    }
    #endif

    /// Phase 2 will populate this with the bundled `DemoEmails.json` dataset.
    /// Kept as a placeholder in Phase 1 so the launch-argument plumbing is real
    /// and testable from day one.
    var bannerText: String {
        isActive ? "Review Mode — demo account loaded" : ""
    }
}
