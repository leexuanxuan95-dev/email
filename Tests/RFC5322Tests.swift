import XCTest
@testable import Brevity

final class RFC5322Tests: XCTestCase {

    // MARK: - EncodedWord

    func test_encodedWord_decodesBase64UTF8() {
        // "こんにちは"
        let s = "=?UTF-8?B?44GT44KT44Gr44Gh44Gv?="
        XCTAssertEqual(EncodedWord.decode(s), "こんにちは")
    }

    func test_encodedWord_decodesQuotedPrintableUTF8() {
        // "Café"
        let s = "=?UTF-8?Q?Caf=C3=A9?="
        XCTAssertEqual(EncodedWord.decode(s), "Café")
    }

    func test_encodedWord_handlesPlainPrefix() {
        let s = "Re: =?UTF-8?B?aGVsbG8=?= world"
        XCTAssertEqual(EncodedWord.decode(s), "Re: hello world")
    }

    func test_encodedWord_swallowsWhitespaceBetweenWords() {
        let s = "=?UTF-8?B?44GT?= =?UTF-8?B?44KT?="
        XCTAssertEqual(EncodedWord.decode(s), "こん")
    }

    func test_encodedWord_passesThroughMalformed() {
        let s = "=?UTF-8?B?bad payload"  // missing terminator
        XCTAssertTrue(EncodedWord.decode(s).contains("=?"))
    }

    func test_encodedWord_qDecodesUnderscoreToSpace() {
        let s = "=?UTF-8?Q?hello_world?="
        XCTAssertEqual(EncodedWord.decode(s), "hello world")
    }

    // MARK: - Message parsing

    func test_parse_minimalASCIIMessage() throws {
        let raw = """
        From: alice@example.com\r
        To: bob@example.com\r
        Subject: Hello\r
        Date: Mon, 22 May 2026 10:00:00 +0000\r
        Message-ID: <abc@example.com>\r
        Content-Type: text/plain; charset=UTF-8\r
        \r
        Hello world.\r
        """
        let parsed = try MessageParser.parse(raw.data(using: .utf8)!)
        XCTAssertEqual(parsed.from.address, "alice@example.com")
        XCTAssertEqual(parsed.to.first?.address, "bob@example.com")
        XCTAssertEqual(parsed.subject, "Hello")
        XCTAssertEqual(parsed.messageID, "abc@example.com")
        XCTAssertTrue(parsed.plainBody.contains("Hello world."))
    }

    func test_parse_multipartAlternative_picksPlainAndHTML() throws {
        let raw = "Content-Type: multipart/alternative; boundary=\"BOUND\"\r\n\r\n" +
            "--BOUND\r\n" +
            "Content-Type: text/plain; charset=UTF-8\r\n\r\n" +
            "Hello plain\r\n" +
            "--BOUND\r\n" +
            "Content-Type: text/html; charset=UTF-8\r\n\r\n" +
            "<html><body><p>Hello <b>HTML</b></p></body></html>\r\n" +
            "--BOUND--\r\n"
        let parsed = try MessageParser.parse(raw.data(using: .utf8)!)
        XCTAssertTrue(parsed.plainBody.contains("Hello plain"))
        XCTAssertNotNil(parsed.htmlBody)
        XCTAssertTrue(parsed.htmlBody?.contains("HTML") == true)
    }

    func test_parse_quotedPrintableBody() throws {
        let raw = """
        Content-Type: text/plain; charset=UTF-8\r
        Content-Transfer-Encoding: quoted-printable\r
        \r
        Caf=C3=A9 at noon.\r
        """
        let parsed = try MessageParser.parse(raw.data(using: .utf8)!)
        XCTAssertTrue(parsed.plainBody.contains("Café"))
    }

    func test_parse_encodedSubjectIsDecoded() throws {
        let raw = """
        From: a@a.com\r
        To: b@b.com\r
        Subject: =?UTF-8?B?Q2Fmw6k=?=\r
        Content-Type: text/plain; charset=UTF-8\r
        \r
        body\r
        """
        let parsed = try MessageParser.parse(raw.data(using: .utf8)!)
        XCTAssertEqual(parsed.subject, "Café")
    }

    func test_parse_foldedHeaders() throws {
        let raw = """
        From: alice@example.com\r
        To: bob@example.com,\r
         carol@example.com\r
        Subject: A really\r
         long subject line\r
        Content-Type: text/plain\r
        \r
        body\r
        """
        let parsed = try MessageParser.parse(raw.data(using: .utf8)!)
        XCTAssertEqual(parsed.to.count, 2)
        XCTAssertEqual(parsed.subject, "A really long subject line")
    }

    func test_parse_addressListWithDisplayName() {
        let addrs = MessageParser.parseAddressList(#""Alice Smith" <alice@example.com>, bob@example.com (Bob)"#)
        XCTAssertEqual(addrs.count, 2)
        XCTAssertEqual(addrs[0].name, "Alice Smith")
        XCTAssertEqual(addrs[0].address, "alice@example.com")
        XCTAssertEqual(addrs[1].address, "bob@example.com")
    }

    // MARK: - HTMLToText

    func test_htmlToText_stripsTagsAndDecodesEntities() {
        let html = "<p>Hello &amp; <b>world</b></p><br><p>Line 2 &#x1F600;</p>"
        let text = HTMLToText.convert(html)
        XCTAssertTrue(text.contains("Hello & world"))
        XCTAssertTrue(text.contains("Line 2"))
        XCTAssertFalse(text.contains("<"))
        XCTAssertFalse(text.contains(">"))
    }

    func test_htmlToText_stripsScriptAndStyle() {
        let html = "<style>p{color:red}</style><p>visible</p><script>alert(1)</script>"
        let text = HTMLToText.convert(html)
        XCTAssertEqual(text, "visible")
    }
}
