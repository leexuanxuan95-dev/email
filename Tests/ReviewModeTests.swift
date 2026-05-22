import XCTest
@testable import Brevity

@MainActor
final class ReviewModeTests: XCTestCase {

    override func setUp() {
        super.setUp()
        ReviewMode.shared.resetForTesting()
    }

    func test_reviewMode_inactiveByDefault() {
        let mode = ReviewMode.shared
        XCTAssertFalse(mode.isActive, "ReviewMode must be off when launched without --review-mode")
    }

    func test_reviewMode_activatesOnFlag() {
        let mode = ReviewMode.shared
        mode.activateIfRequested(arguments: ["Brevity", "--review-mode"])
        XCTAssertTrue(mode.isActive)
        XCTAssertEqual(mode.bannerText, "Review Mode — demo account loaded")
    }

    func test_reviewMode_ignoresOtherArgs() {
        let mode = ReviewMode.shared
        mode.activateIfRequested(arguments: ["Brevity", "--debug-mode"])
        XCTAssertFalse(mode.isActive)
    }
}
