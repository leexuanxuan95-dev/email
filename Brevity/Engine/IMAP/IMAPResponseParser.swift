import Foundation

/// Streaming-friendly IMAP response parser. Feed bytes via `feed(_:)`; pull
/// completed lines and untagged/tagged responses out via `nextLine()` and
/// `consumeResponse(tag:)`. The parser handles literal-string framing
/// (`{N}\r\nbytes`) which crosses line boundaries.
final class IMAPResponseParser: @unchecked Sendable {

    private var buffer = Data()

    func feed(_ data: Data) {
        buffer.append(data)
    }

    /// Returns the next logical IMAP line (with literal bytes inlined into the
    /// returned `Line.text` for textual parts and isolated in `Line.literals`).
    func nextLine() -> Line? {
        guard let line = readOneLine() else { return nil }
        var literals: [Data] = []
        var text = line

        // Greedy: consume any trailing literals (`{N}\r\n`) at end of line.
        while let r = text.range(of: #"\{(\d+)\}$"#, options: .regularExpression) {
            let countStr = text[text.index(after: r.lowerBound)..<text.index(before: r.upperBound)]
            guard let count = Int(countStr) else { break }
            guard buffer.count >= count else {
                // not enough bytes yet; put the line back so we wait
                let restored = (text + "\r\n").data(using: .utf8) ?? Data()
                buffer = restored + buffer
                return nil
            }
            let literalData = buffer.prefix(count)
            buffer.removeFirst(count)
            literals.append(Data(literalData))
            // Remove the literal marker from the text portion
            text.removeSubrange(r)
            // The next line of text in IMAP follows the literal — read & append
            guard let cont = readOneLine() else {
                // Continuation line not yet present; stash and wait
                let restored = (text + "\r\n").data(using: .utf8) ?? Data()
                buffer = Data(literalData) + restored + buffer
                return nil
            }
            text += cont
        }
        return Line(text: text, literals: literals)
    }

    /// Reads up to the next CRLF (or bare LF). Returns the text without the
    /// terminator, or nil if no full line is buffered yet.
    private func readOneLine() -> String? {
        if let r = buffer.range(of: Data([0x0D, 0x0A])) {
            let lineData = buffer.subdata(in: 0..<r.lowerBound)
            buffer.removeSubrange(0..<r.upperBound)
            return String(data: lineData, encoding: .utf8) ?? String(data: lineData, encoding: .isoLatin1)
        }
        if let r = buffer.range(of: Data([0x0A])) {
            let lineData = buffer.subdata(in: 0..<r.lowerBound)
            buffer.removeSubrange(0..<r.upperBound)
            return String(data: lineData, encoding: .utf8) ?? String(data: lineData, encoding: .isoLatin1)
        }
        return nil
    }

    struct Line: Equatable, Sendable {
        var text: String
        var literals: [Data]
    }
}

// MARK: - Response classification

enum IMAPResponse: Equatable, Sendable {
    case untagged(IMAPUntagged)
    case tagged(tag: String, status: IMAPStatus, text: String)
    case continuationRequest(String)  // server is waiting for our data ("+ go ahead")
    case unknown(String)
}

enum IMAPStatus: String, Sendable {
    case OK, NO, BAD, BYE, PREAUTH
}

enum IMAPUntagged: Equatable, Sendable {
    case capability([String])
    case exists(Int)
    case recent(Int)
    case fetch(uid: Int?, attributes: [String: String], literals: [Data])
    case search([Int])
    case list(attributes: [String], delimiter: String?, name: String)
    case status(mailbox: String, attributes: [String: Int])
    case bye(String)
    case other(String)
}

enum IMAPResponseClassifier {

    /// Classify a parsed `Line` into an `IMAPResponse`. Tag-matching is the
    /// caller's responsibility.
    static func classify(_ line: IMAPResponseParser.Line) -> IMAPResponse {
        let text = line.text
        if text.hasPrefix("+ ") {
            return .continuationRequest(String(text.dropFirst(2)))
        }
        if text.hasPrefix("* ") {
            return .untagged(parseUntagged(String(text.dropFirst(2)), literals: line.literals))
        }
        // Tagged: `<tag> OK <text>`
        let parts = text.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        if parts.count >= 2, let status = IMAPStatus(rawValue: String(parts[1])) {
            let tag = String(parts[0])
            let trailing = parts.count >= 3 ? String(parts[2]) : ""
            return .tagged(tag: tag, status: status, text: trailing)
        }
        return .unknown(text)
    }

    private static func parseUntagged(_ body: String, literals: [Data]) -> IMAPUntagged {
        // Patterns we care about:
        //   CAPABILITY IMAP4rev1 IDLE ...
        //   N EXISTS
        //   N RECENT
        //   N FETCH (...)
        //   SEARCH 1 2 3
        //   LIST (\HasNoChildren) "/" "INBOX"
        //   STATUS "INBOX" (MESSAGES 12 UNSEEN 3)
        //   BYE Logging out

        if body.hasPrefix("CAPABILITY ") {
            let caps = body.dropFirst("CAPABILITY ".count).split(separator: " ").map { String($0) }
            return .capability(caps)
        }

        if body.hasPrefix("BYE") {
            return .bye(String(body.dropFirst(3)).trimmingCharacters(in: .whitespaces))
        }

        if body.hasPrefix("SEARCH") {
            let rest = body.dropFirst("SEARCH".count).trimmingCharacters(in: .whitespaces)
            let nums = rest.split(separator: " ").compactMap { Int($0) }
            return .search(nums)
        }

        if body.hasPrefix("LIST ") {
            return parseList(body)
        }

        if body.hasPrefix("STATUS ") {
            return parseStatus(body)
        }

        // Numeric-prefixed forms.
        let segs = body.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        if segs.count >= 2, let n = Int(segs[0]) {
            switch String(segs[1]) {
            case "EXISTS": return .exists(n)
            case "RECENT": return .recent(n)
            case "FETCH":
                let attrText = segs.count >= 3 ? String(segs[2]) : "()"
                return parseFetch(seq: n, attrText: attrText, literals: literals)
            default: break
            }
        }
        return .other(body)
    }

    private static func parseList(_ body: String) -> IMAPUntagged {
        // LIST (\HasNoChildren) "/" "INBOX"
        let rest = String(body.dropFirst("LIST ".count))
        guard let openParen = rest.firstIndex(of: "("),
              let closeParen = rest.firstIndex(of: ")") else {
            return .other(body)
        }
        let attrSlice = rest[rest.index(after: openParen)..<closeParen]
        let attrs = attrSlice.split(separator: " ").map { String($0) }
        var remainder = rest[rest.index(after: closeParen)...].trimmingCharacters(in: .whitespaces)
        // delimiter
        var delim: String?
        if remainder.hasPrefix("NIL") {
            remainder = String(remainder.dropFirst(3)).trimmingCharacters(in: .whitespaces)
        } else if remainder.hasPrefix("\"") {
            if let end = remainder.dropFirst().firstIndex(of: "\"") {
                delim = String(remainder[remainder.index(after: remainder.startIndex)..<end])
                remainder = String(remainder[remainder.index(after: end)...]).trimmingCharacters(in: .whitespaces)
            }
        }
        // name
        var name = remainder
        if name.hasPrefix("\""), name.hasSuffix("\"") {
            name = String(name.dropFirst().dropLast())
        }
        return .list(attributes: attrs, delimiter: delim, name: name)
    }

    private static func parseStatus(_ body: String) -> IMAPUntagged {
        // STATUS "INBOX" (MESSAGES 12 UNSEEN 3)
        let rest = String(body.dropFirst("STATUS ".count))
        var mailbox = ""
        var remainder = rest
        if remainder.hasPrefix("\"") {
            if let end = remainder.dropFirst().firstIndex(of: "\"") {
                mailbox = String(remainder[remainder.index(after: remainder.startIndex)..<end])
                remainder = String(remainder[remainder.index(after: end)...]).trimmingCharacters(in: .whitespaces)
            }
        } else if let space = remainder.firstIndex(of: " ") {
            mailbox = String(remainder[..<space])
            remainder = String(remainder[remainder.index(after: space)...])
        }
        var attrs: [String: Int] = [:]
        if let openParen = remainder.firstIndex(of: "("),
           let closeParen = remainder.lastIndex(of: ")") {
            let inner = remainder[remainder.index(after: openParen)..<closeParen]
            let tokens = inner.split(separator: " ").map { String($0) }
            var i = 0
            while i + 1 < tokens.count {
                if let v = Int(tokens[i + 1]) { attrs[tokens[i]] = v }
                i += 2
            }
        }
        return .status(mailbox: mailbox, attributes: attrs)
    }

    private static func parseFetch(seq: Int, attrText: String, literals: [Data]) -> IMAPUntagged {
        // attrText looks like `(UID 12 FLAGS (\Seen) BODY[HEADER] "..." )` or with
        // literals already substituted by the line parser.
        var inner = attrText.trimmingCharacters(in: .whitespaces)
        if inner.hasPrefix("("), inner.hasSuffix(")") {
            inner = String(inner.dropFirst().dropLast())
        }

        var attrs: [String: String] = [:]
        var uid: Int?
        var literalQueue = literals[...]

        var tokens: [String] = []
        var depth = 0
        var current = ""
        var inQuotes = false
        for ch in inner {
            if ch == "\"" { inQuotes.toggle(); current.append(ch); continue }
            if !inQuotes && ch == "(" { depth += 1; current.append(ch); continue }
            if !inQuotes && ch == ")" { depth -= 1; current.append(ch); continue }
            if !inQuotes && depth == 0 && ch == " " {
                if !current.isEmpty { tokens.append(current); current = "" }
                continue
            }
            current.append(ch)
        }
        if !current.isEmpty { tokens.append(current) }

        var i = 0
        while i + 1 < tokens.count {
            let key = tokens[i].uppercased()
            var value = tokens[i + 1]

            if value == "{LITERAL}", let lit = literalQueue.first {
                literalQueue = literalQueue.dropFirst()
                value = String(data: lit, encoding: .utf8) ?? String(data: lit, encoding: .isoLatin1) ?? ""
            }

            if key == "UID", let n = Int(value) { uid = n }
            attrs[key] = value
            i += 2
        }
        _ = seq
        return .fetch(uid: uid, attributes: attrs, literals: literals)
    }
}
