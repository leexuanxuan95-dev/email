import XCTest
@testable import Brevity

final class AITests: XCTestCase {

    // MARK: - Extractive summarizer

    func test_extractive_shortText_returnsAsIs() async throws {
        let summarizer = ExtractiveSummarizer()
        let input = "Hello. World. Goodbye."
        let summary = try await summarizer.summarize(input)
        XCTAssertEqual(summary, "Hello. World. Goodbye.")
    }

    func test_extractive_returnsAtMostThreeSentences() async throws {
        let summarizer = ExtractiveSummarizer()
        let input = """
        The team meeting is scheduled for Tuesday at 2 PM. Please review the attached \
        agenda before then. We will be discussing the Q3 launch plan. Sarah will lead \
        the engineering update. Mark will cover the design review. Bring questions and \
        a fresh cup of coffee. The meeting will run for 90 minutes.
        """
        let summary = try await summarizer.summarize(input)
        let sentences = summary.split(whereSeparator: { ".!?".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        XCTAssertLessThanOrEqual(sentences.count, 3)
    }

    func test_extractive_stripsQuotedReply() async throws {
        let summarizer = ExtractiveSummarizer()
        let input = """
        Thanks for the quick reply. The proposal looks great. Let's move forward.

        On Wed, May 21, 2026, Sarah <sarah@x.com> wrote:
        > Here's the original proposal text that should be excluded.
        > It contains lots of stuff we don't need to summarize.
        """
        let summary = try await summarizer.summarize(input)
        XCTAssertFalse(summary.contains("original proposal text"))
    }

    func test_extractive_replyAlwaysReturnsPlaceholder() async throws {
        let summarizer = ExtractiveSummarizer()
        let reply = try await summarizer.reply(to: "anything", tone: .short)
        XCTAssertTrue(reply.lowercased().contains("requires"))
    }

    // MARK: - Sentence splitting

    func test_extractive_splitSentencesHandlesAbbreviations() {
        let summarizer = ExtractiveSummarizer()
        let text = "Dr. Smith arrived. He brought Mr. Brown's notes."
        let sentences = summarizer.splitSentences(text)
        // NLTokenizer should produce two sentences here.
        XCTAssertEqual(sentences.count, 2)
    }

    // MARK: - Classifier

    func test_classifier_detectsReceipt() {
        let cat = MailClassifier().classify(
            subject: "Your receipt from Stripe",
            body: "Payment received. Total: $49.99. Order #12345.",
            from: "noreply@stripe.com"
        )
        XCTAssertEqual(cat, .receipt)
    }

    func test_classifier_detectsTravel() {
        let cat = MailClassifier().classify(
            subject: "Boarding pass for SFO → JFK",
            body: "Your itinerary is ready. Check-in opens 24 hours before departure.",
            from: "noreply@united.com"
        )
        XCTAssertEqual(cat, .travel)
    }

    func test_classifier_detectsPromotion() {
        let cat = MailClassifier().classify(
            subject: "50% off everything — limited time!",
            body: "Save up to $200 today only. Promo code: SUMMER. Unsubscribe at bottom.",
            from: "deals@retailer.com"
        )
        XCTAssertEqual(cat, .promotion)
    }

    func test_classifier_detectsNotification() {
        let cat = MailClassifier().classify(
            subject: "Verify your account",
            body: "Your verification code is 123456. Do not share this code.",
            from: "no-reply@auth.example.com"
        )
        XCTAssertEqual(cat, .notification)
    }

    func test_classifier_detectsSocial() {
        let cat = MailClassifier().classify(
            subject: "Jane Doe mentioned you",
            body: "Jane Doe tagged you in a comment on a post.",
            from: "noreply@linkedin.com"
        )
        XCTAssertEqual(cat, .social)
    }

    func test_classifier_communicationOnReplyMarkers() {
        let cat = MailClassifier().classify(
            subject: "Re: Proposal feedback",
            body: "Thanks for the proposal. A few thoughts inline below.",
            from: "sarah@example.com"
        )
        XCTAssertEqual(cat, .communication)
    }
}
