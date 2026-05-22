import XCTest
@testable import Brevity

@MainActor
final class ReviewModeTests: XCTestCase {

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
}
