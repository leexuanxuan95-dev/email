import XCTest
@testable import Brevity

final class PhishingDetectorTests: XCTestCase {

    func test_flagsObviousAccountReactivationScam() {
        XCTAssertTrue(PhishingDetector.likelyPhishing(
            subject: "Action required: verify your account",
            body: "Your account has been suspended. Click here to reactivate.",
            from: "noreply@scam-paypal.com"
        ))
    }

    func test_flagsVerificationCodeFromSuspiciousSender() {
        XCTAssertTrue(PhishingDetector.likelyPhishing(
            subject: "Unusual sign-in to your Apple ID",
            body: "We have detected suspicious activity on your account.",
            from: "support@apple-id-verify.com"
        ))
    }

    func test_flagsBrandImpersonationFromGmail() {
        XCTAssertTrue(PhishingDetector.likelyPhishing(
            subject: "Important — verify your bofa account",
            body: "We need you to verify your Bank of America login.",
            from: "real.bofa.support@gmail.com"
        ))
    }

    func test_doesNotFlagNormalCommunication() {
        XCTAssertFalse(PhishingDetector.likelyPhishing(
            subject: "Q3 launch plan",
            body: "Sarah, can we finalize the launch date by Friday?",
            from: "sarah@company.com"
        ))
    }

    func test_doesNotFlagNormalReceipt() {
        XCTAssertFalse(PhishingDetector.likelyPhishing(
            subject: "Your receipt from Stripe",
            body: "Payment of $29.99 received. Order #BRV-1234.",
            from: "receipts@stripe.com"
        ))
    }
}
