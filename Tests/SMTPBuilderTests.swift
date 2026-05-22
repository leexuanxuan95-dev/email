import XCTest
@testable import Brevity

final class SMTPBuilderTests: XCTestCase {

    func test_build_minimalPlainTextMessage() {
        let draft = DraftMessage(
            from: MailAddress(name: "Alice", address: "alice@example.com"),
            to: [MailAddress(name: nil, address: "bob@example.com")],
            cc: [],
            bcc: [],
            subject: "Hello",
            plainBody: "Hi Bob.",
            htmlBody: nil,
            attachments: [],
            inReplyTo: nil,
            references: [],
            messageID: "<abc@example.com>",
            date: Date(timeIntervalSince1970: 1_716_385_200)
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertTrue(text.contains("From: \"Alice\" <alice@example.com>"))
        XCTAssertTrue(text.contains("To: bob@example.com"))
        XCTAssertTrue(text.contains("Subject: Hello"))
        XCTAssertTrue(text.contains("Message-ID: <abc@example.com>"))
        XCTAssertTrue(text.contains("MIME-Version: 1.0"))
        XCTAssertTrue(text.contains("Content-Type: text/plain"))
        XCTAssertTrue(text.contains("Hi Bob."))
    }

    func test_build_encodesUTF8SubjectAsBase64() {
        let draft = DraftMessage(
            from: MailAddress(name: nil, address: "a@a.com"),
            to: [MailAddress(name: nil, address: "b@b.com")],
            cc: [], bcc: [],
            subject: "Café",
            plainBody: "x",
            htmlBody: nil,
            attachments: [],
            inReplyTo: nil, references: [],
            messageID: "<x@x>",
            date: Date()
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertTrue(text.contains("=?UTF-8?B?"), "Expected encoded-word subject")
    }

    func test_build_multipartAlternativeWhenHTMLPresent() {
        let draft = DraftMessage(
            from: MailAddress(name: nil, address: "a@a.com"),
            to: [MailAddress(name: nil, address: "b@b.com")],
            cc: [], bcc: [],
            subject: "S",
            plainBody: "plain",
            htmlBody: "<p>html</p>",
            attachments: [],
            inReplyTo: nil, references: [],
            messageID: "<x@x>",
            date: Date()
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertTrue(text.contains("multipart/alternative"))
        XCTAssertTrue(text.contains("text/plain"))
        XCTAssertTrue(text.contains("text/html"))
    }

    func test_build_omitsBccFromWireOutput() {
        let draft = DraftMessage(
            from: MailAddress(name: nil, address: "a@a.com"),
            to: [MailAddress(name: nil, address: "b@b.com")],
            cc: [],
            bcc: [MailAddress(name: nil, address: "c@c.com")],
            subject: "S",
            plainBody: "x",
            htmlBody: nil,
            attachments: [],
            inReplyTo: nil, references: [],
            messageID: "<x@x>",
            date: Date()
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertFalse(text.contains("Bcc"))
        XCTAssertFalse(text.contains("c@c.com"))
    }

    func test_build_attachmentBase64WrappedAt76Chars() {
        let attachment = DraftAttachment(
            filename: "report.pdf",
            mimeType: "application/pdf",
            data: Data(repeating: 0xAB, count: 500)
        )
        let draft = DraftMessage(
            from: MailAddress(name: nil, address: "a@a.com"),
            to: [MailAddress(name: nil, address: "b@b.com")],
            cc: [], bcc: [],
            subject: "S",
            plainBody: "x",
            htmlBody: nil,
            attachments: [attachment],
            inReplyTo: nil, references: [],
            messageID: "<x@x>",
            date: Date()
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertTrue(text.contains("multipart/mixed"))
        XCTAssertTrue(text.contains("application/pdf"))
        XCTAssertTrue(text.contains("filename=\"report.pdf\""))
        XCTAssertTrue(text.contains("Content-Transfer-Encoding: base64"))
        // Find the base64 body and check line widths
        for line in text.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            // base64 lines are pure A-Z/a-z/0-9/+/=
            let isB64Line = trimmed.count > 30 && trimmed.allSatisfy {
                $0.isLetter || $0.isNumber || $0 == "+" || $0 == "/" || $0 == "="
            }
            if isB64Line {
                XCTAssertLessThanOrEqual(trimmed.count, 76, "Base64 line exceeds 76 chars")
            }
        }
    }

    func test_build_writesInReplyToAndReferences() {
        let draft = DraftMessage(
            from: MailAddress(name: nil, address: "a@a.com"),
            to: [MailAddress(name: nil, address: "b@b.com")],
            cc: [], bcc: [],
            subject: "Re: Hello",
            plainBody: "x",
            htmlBody: nil,
            attachments: [],
            inReplyTo: "abc@x.com",
            references: ["abc@x.com", "def@x.com"],
            messageID: "<new@x.com>",
            date: Date()
        )
        let bytes = SMTPMessageBuilder.build(draft)
        let text = String(data: bytes, encoding: .utf8) ?? ""
        XCTAssertTrue(text.contains("In-Reply-To: <abc@x.com>"))
        XCTAssertTrue(text.contains("References: <abc@x.com> <def@x.com>"))
    }
}
