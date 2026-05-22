import XCTest
@testable import Brevity

final class IMAPParserTests: XCTestCase {

    func test_parser_parsesSimpleTaggedOK() {
        let parser = IMAPResponseParser()
        parser.feed(Data("A001 OK LOGIN completed\r\n".utf8))
        let line = parser.nextLine()
        XCTAssertNotNil(line)
        let response = IMAPResponseClassifier.classify(line!)
        if case .tagged(let tag, let status, _) = response {
            XCTAssertEqual(tag, "A001")
            XCTAssertEqual(status, .OK)
        } else {
            XCTFail("Expected tagged response")
        }
    }

    func test_parser_parsesUntaggedCapability() {
        let parser = IMAPResponseParser()
        parser.feed(Data("* CAPABILITY IMAP4rev1 IDLE LITERAL+ UIDPLUS MOVE\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .capability(let caps) = u {
            XCTAssertTrue(caps.contains("IMAP4rev1"))
            XCTAssertTrue(caps.contains("IDLE"))
            XCTAssertTrue(caps.contains("MOVE"))
        } else {
            XCTFail("Expected capability")
        }
    }

    func test_parser_parsesExists() {
        let parser = IMAPResponseParser()
        parser.feed(Data("* 1234 EXISTS\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .exists(let n) = u {
            XCTAssertEqual(n, 1234)
        } else {
            XCTFail("Expected EXISTS")
        }
    }

    func test_parser_parsesSearch() {
        let parser = IMAPResponseParser()
        parser.feed(Data("* SEARCH 1 5 9 42\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .search(let ids) = u {
            XCTAssertEqual(ids, [1, 5, 9, 42])
        } else {
            XCTFail("Expected SEARCH")
        }
    }

    func test_parser_parsesList() {
        let parser = IMAPResponseParser()
        parser.feed(Data("* LIST (\\HasNoChildren) \"/\" \"INBOX\"\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .list(let attrs, let delim, let name) = u {
            XCTAssertEqual(attrs, ["\\HasNoChildren"])
            XCTAssertEqual(delim, "/")
            XCTAssertEqual(name, "INBOX")
        } else {
            XCTFail("Expected LIST")
        }
    }

    func test_parser_parsesStatus() {
        let parser = IMAPResponseParser()
        parser.feed(Data("* STATUS \"INBOX\" (MESSAGES 12 UNSEEN 3)\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .status(let mbox, let attrs) = u {
            XCTAssertEqual(mbox, "INBOX")
            XCTAssertEqual(attrs["MESSAGES"], 12)
            XCTAssertEqual(attrs["UNSEEN"], 3)
        } else {
            XCTFail("Expected STATUS")
        }
    }

    func test_parser_parsesContinuationRequest() {
        let parser = IMAPResponseParser()
        parser.feed(Data("+ Ready for additional command text\r\n".utf8))
        let line = parser.nextLine()!
        let response = IMAPResponseClassifier.classify(line)
        if case .continuationRequest(let text) = response {
            XCTAssertTrue(text.contains("Ready"))
        } else {
            XCTFail("Expected continuation")
        }
    }

    func test_parser_streamsAcrossMultipleFeeds() {
        let parser = IMAPResponseParser()
        parser.feed(Data("A001 OK ".utf8))
        XCTAssertNil(parser.nextLine())
        parser.feed(Data("completed\r\n".utf8))
        let line = parser.nextLine()
        XCTAssertNotNil(line)
        XCTAssertTrue(line!.text.contains("OK"))
    }

    func test_commands_loginIsSerializedQuoted() {
        let lines = IMAPCommands.login(tag: "A001", username: "alice", password: "secret")
        XCTAssertEqual(lines.count, 1)
        if case .text(let s) = lines[0] {
            XCTAssertTrue(s.contains("A001 LOGIN"))
            XCTAssertTrue(s.contains("\"alice\""))
            XCTAssertTrue(s.contains("\"secret\""))
        } else {
            XCTFail("Expected text line")
        }
    }

    func test_commands_xoauth2EncodesBase64() {
        let lines = IMAPCommands.xoauth2(tag: "A002", email: "u@x.com", accessToken: "TOK")
        if case .text(let s) = lines[0] {
            XCTAssertTrue(s.hasPrefix("A002 AUTHENTICATE XOAUTH2 "))
            // payload should decode to known string
            let b64 = s.replacingOccurrences(of: "A002 AUTHENTICATE XOAUTH2 ", with: "")
            let decoded = Data(base64Encoded: b64).flatMap { String(data: $0, encoding: .utf8) }
            XCTAssertEqual(decoded, "user=u@x.com\u{0001}auth=Bearer TOK\u{0001}\u{0001}")
        } else {
            XCTFail("Expected text line")
        }
    }
}
