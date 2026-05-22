import XCTest
@testable import Brevity

final class MailRulesTests: XCTestCase {

    private func makeMessage(from address: String = "alice@example.com",
                             subject: String = "Hello",
                             body: String = "How are you?") -> ParsedMessage {
        ParsedMessage(
            messageID: "x@x",
            subject: subject,
            from: MailAddress(name: nil, address: address),
            to: [MailAddress(name: nil, address: "me@example.com")],
            cc: [],
            date: Date(),
            inReplyTo: nil,
            references: [],
            headers: [:],
            plainBody: body,
            htmlBody: nil,
            attachments: []
        )
    }

    func test_matchesFromAddressEquals() {
        let rule = MailRuleSpec(
            name: "Boss flag",
            field: .from, comparator: .equals, value: "boss@example.com",
            action: .star, isEnabled: true
        )
        XCTAssertTrue(rule.matches(makeMessage(from: "boss@example.com")))
        XCTAssertFalse(rule.matches(makeMessage(from: "alice@example.com")))
    }

    func test_matchesSubjectContains() {
        let rule = MailRuleSpec(
            name: "Newsletters",
            field: .subject, comparator: .contains, value: "newsletter",
            action: .moveTo(folder: "Other"), isEnabled: true
        )
        XCTAssertTrue(rule.matches(makeMessage(subject: "The Monthly Newsletter")))
        XCTAssertFalse(rule.matches(makeMessage(subject: "Q3 plan")))
    }

    func test_matchesBodyEndsWith() {
        let rule = MailRuleSpec(
            name: "Sales sig",
            field: .body, comparator: .endsWith, value: "unsubscribe",
            action: .archive, isEnabled: true
        )
        XCTAssertTrue(rule.matches(makeMessage(body: "Click here to unsubscribe")))
    }

    func test_disabledRuleDoesNotMatch() {
        let rule = MailRuleSpec(
            name: "x",
            field: .from, comparator: .equals, value: "boss@example.com",
            action: .star, isEnabled: false
        )
        XCTAssertNil(MailRulesEngine.firstMatch(
            for: makeMessage(from: "boss@example.com"),
            rules: [rule]
        ))
    }

    func test_firstMatchWins() {
        let r1 = MailRuleSpec(name: "subject any",
                              field: .subject, comparator: .contains, value: "hello",
                              action: .star, isEnabled: true)
        let r2 = MailRuleSpec(name: "from any",
                              field: .from, comparator: .equals, value: "alice@example.com",
                              action: .archive, isEnabled: true)
        let match = MailRulesEngine.firstMatch(for: makeMessage(), rules: [r1, r2])
        XCTAssertEqual(match?.name, "subject any")
    }
}
