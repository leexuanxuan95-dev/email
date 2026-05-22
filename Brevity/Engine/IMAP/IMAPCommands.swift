import Foundation

/// IMAP4rev1 (RFC 3501) command serialization. Each command is tagged with a
/// monotonic identifier and terminated with CRLF. The serializer never quotes
/// what is already inside a literal `{N}\r\nbytes`; literals are only used for
/// LOGIN where credentials may include unsafe characters.
enum IMAPCommands {

    /// Builds a `LOGIN` command. For ASCII-safe usernames/passwords a quoted
    /// string is used; otherwise the value is sent as an IMAP literal.
    static func login(tag: String, username: String, password: String) -> [IMAPLine] {
        return loginOrAuth(tag: tag, command: "LOGIN", args: [username, password])
    }

    /// Builds an `AUTHENTICATE XOAUTH2 <token>` command. The XOAUTH2 SASL token
    /// is the base64 of `"user=<email>\x01auth=Bearer <token>\x01\x01"`.
    static func xoauth2(tag: String, email: String, accessToken: String) -> [IMAPLine] {
        let payload = "user=\(email)\u{0001}auth=Bearer \(accessToken)\u{0001}\u{0001}"
        let b64 = Data(payload.utf8).base64EncodedString()
        return [.text("\(tag) AUTHENTICATE XOAUTH2 \(b64)")]
    }

    static func capability(tag: String) -> [IMAPLine] {
        [.text("\(tag) CAPABILITY")]
    }

    static func list(tag: String, reference: String, mailbox: String) -> [IMAPLine] {
        [.text("\(tag) LIST \"\(quote(reference))\" \"\(quote(mailbox))\"")]
    }

    static func select(tag: String, mailbox: String) -> [IMAPLine] {
        [.text("\(tag) SELECT \"\(quote(mailbox))\"")]
    }

    static func examine(tag: String, mailbox: String) -> [IMAPLine] {
        [.text("\(tag) EXAMINE \"\(quote(mailbox))\"")]
    }

    static func uidSearch(tag: String, criteria: String) -> [IMAPLine] {
        [.text("\(tag) UID SEARCH \(criteria)")]
    }

    /// Fetches headers + 500-byte body preview for a UID range. Uses PEEK so
    /// the seen flag is not set.
    static func uidFetchHeaders(tag: String, uidRange: String) -> [IMAPLine] {
        let items = "(UID FLAGS INTERNALDATE RFC822.SIZE BODY.PEEK[HEADER] BODY.PEEK[1]<0.500>)"
        return [.text("\(tag) UID FETCH \(uidRange) \(items)")]
    }

    static func uidFetchFullBody(tag: String, uid: Int) -> [IMAPLine] {
        [.text("\(tag) UID FETCH \(uid) (UID FLAGS BODY.PEEK[])")]
    }

    static func uidStoreFlags(tag: String, uid: Int, addFlags: [String], removeFlags: [String]) -> [IMAPLine] {
        var lines: [IMAPLine] = []
        if !addFlags.isEmpty {
            lines.append(.text("\(tag) UID STORE \(uid) +FLAGS (\(addFlags.joined(separator: " ")))"))
        }
        if !removeFlags.isEmpty {
            lines.append(.text("\(tag) UID STORE \(uid) -FLAGS (\(removeFlags.joined(separator: " ")))"))
        }
        return lines
    }

    static func uidMove(tag: String, uid: Int, mailbox: String) -> [IMAPLine] {
        [.text("\(tag) UID MOVE \(uid) \"\(quote(mailbox))\"")]
    }

    static func uidCopy(tag: String, uid: Int, mailbox: String) -> [IMAPLine] {
        [.text("\(tag) UID COPY \(uid) \"\(quote(mailbox))\"")]
    }

    static func expunge(tag: String) -> [IMAPLine] {
        [.text("\(tag) EXPUNGE")]
    }

    static func idle(tag: String) -> [IMAPLine] {
        [.text("\(tag) IDLE")]
    }

    static func doneFromIdle() -> [IMAPLine] {
        // No tag — sent in the middle of an IDLE.
        [.text("DONE")]
    }

    static func noop(tag: String) -> [IMAPLine] {
        [.text("\(tag) NOOP")]
    }

    static func logout(tag: String) -> [IMAPLine] {
        [.text("\(tag) LOGOUT")]
    }

    // MARK: - Helpers

    private static func loginOrAuth(tag: String, command: String, args: [String]) -> [IMAPLine] {
        // If any argument contains characters that cannot be quoted safely,
        // use IMAP literal encoding `{N}\r\n<bytes>`. Otherwise quote.
        let needsLiteral = args.contains { mustUseLiteral($0) }
        if needsLiteral {
            return literalSequence(tag: tag, command: command, args: args)
        } else {
            let quoted = args.map { "\"\(quote($0))\"" }.joined(separator: " ")
            return [.text("\(tag) \(command) \(quoted)")]
        }
    }

    private static func literalSequence(tag: String, command: String, args: [String]) -> [IMAPLine] {
        var output: [IMAPLine] = []
        var line = "\(tag) \(command)"
        for (i, arg) in args.enumerated() {
            let bytes = Data(arg.utf8)
            line += " {\(bytes.count)}"
            output.append(.text(line))
            output.append(.literal(bytes))
            line = ""
            if i == args.count - 1 {
                output.append(.text(""))  // empty CRLF terminator after final literal
            }
        }
        return output
    }

    private static func mustUseLiteral(_ s: String) -> Bool {
        s.contains("\"") || s.contains("\\") || s.contains("\r") || s.contains("\n") || s.unicodeScalars.contains(where: { $0.value > 0x7F })
    }

    private static func quote(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
         .replacingOccurrences(of: "\"", with: "\\\"")
    }
}

/// A unit of wire output: either a textual line (CRLF appended by the wire
/// layer) or a raw literal blob (the bytes sent after `{N}\r\n`).
enum IMAPLine: Equatable, Sendable {
    case text(String)
    case literal(Data)
}
