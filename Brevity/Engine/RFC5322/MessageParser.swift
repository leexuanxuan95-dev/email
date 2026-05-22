import Foundation

/// Parsed representation of an RFC 5322 message after header decoding and
/// MIME body extraction. Body is normalized to plain text — for HTML mail the
/// `htmlBody` is populated and `plainBody` is the text/plain alternative (or
/// an HTML→text fallback if no alternative exists).
struct ParsedMessage: Sendable, Equatable {
    var messageID: String
    var subject: String
    var from: MailAddress
    var to: [MailAddress]
    var cc: [MailAddress]
    var date: Date?
    var inReplyTo: String?
    var references: [String]
    var headers: [String: String]
    var plainBody: String
    var htmlBody: String?
    var attachments: [MailAttachment]
}

struct MailAddress: Sendable, Equatable, Hashable, Codable {
    var name: String?
    var address: String
}

struct MailAttachment: Sendable, Equatable {
    var filename: String?
    var mimeType: String
    var contentID: String?
    var data: Data
    var inline: Bool
}

enum MessageParseError: Error {
    case malformedHeader
    case malformedBody
}

enum MessageParser {

    /// Top-level entry point. Splits headers from body, decodes headers, walks
    /// the MIME tree, and returns a normalized `ParsedMessage`.
    static func parse(_ raw: Data) throws -> ParsedMessage {
        guard let split = splitHeaderBody(raw) else {
            throw MessageParseError.malformedBody
        }
        let headers = try parseHeaders(split.header)

        let messageID = headers["message-id"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "<>"))
            ?? ""
        let subject = headers["subject"].map(EncodedWord.decode) ?? ""
        let from = parseAddressList(headers["from"] ?? "").first ?? MailAddress(name: nil, address: "")
        let to = parseAddressList(headers["to"] ?? "")
        let cc = parseAddressList(headers["cc"] ?? "")
        let date = headers["date"].flatMap(parseDate)
        let inReplyTo = headers["in-reply-to"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "<>"))
        let references = (headers["references"] ?? "")
            .split(separator: " ")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "<>")) }
            .filter { !$0.isEmpty }

        let contentType = parseContentType(headers["content-type"] ?? "text/plain; charset=us-ascii")
        let transferEncoding = (headers["content-transfer-encoding"] ?? "7bit")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        var plain = ""
        var html: String?
        var attachments: [MailAttachment] = []

        if contentType.type == "multipart" {
            let parts = splitMultipart(body: split.body, boundary: contentType.params["boundary"] ?? "")
            walk(parts: parts) { part in
                appendPart(part, plain: &plain, html: &html, attachments: &attachments)
            }
        } else {
            let decoded = decodeBody(split.body, transferEncoding: transferEncoding)
            let charset = contentType.params["charset"] ?? "utf-8"
            let text = String(data: decoded, encoding: encoding(for: charset)) ?? ""
            if contentType.type == "text" && contentType.subtype == "html" {
                html = text
                plain = HTMLToText.convert(text)
            } else {
                plain = text
            }
        }

        return ParsedMessage(
            messageID: messageID,
            subject: subject,
            from: from,
            to: to,
            cc: cc,
            date: date,
            inReplyTo: inReplyTo,
            references: references,
            headers: headers,
            plainBody: plain,
            htmlBody: html,
            attachments: attachments
        )
    }

    // MARK: - Header / body split

    /// RFC 5322 §2.1: the header section is terminated by an empty line (CRLF
    /// CRLF), and the body follows. We also tolerate LF-only line endings as a
    /// real-world concession.
    static func splitHeaderBody(_ raw: Data) -> (header: Data, body: Data)? {
        let crlf = Data([0x0D, 0x0A, 0x0D, 0x0A])
        let lflf = Data([0x0A, 0x0A])
        if let r = raw.range(of: crlf) {
            return (raw[..<r.lowerBound], raw[r.upperBound...])
        }
        if let r = raw.range(of: lflf) {
            return (raw[..<r.lowerBound], raw[r.upperBound...])
        }
        return (raw, Data())
    }

    // MARK: - Header parsing

    /// Returns a case-insensitive header dictionary (keys lower-cased). Folded
    /// continuation lines (RFC 5322 §2.2.3) are unfolded.
    static func parseHeaders(_ header: Data) throws -> [String: String] {
        guard let text = String(data: header, encoding: .utf8)
            ?? String(data: header, encoding: .isoLatin1) else {
            throw MessageParseError.malformedHeader
        }
        // Unfold: any line beginning with whitespace continues the previous line.
        let logicalLines = unfold(text)
        var dict: [String: String] = [:]
        for line in logicalLines {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = String(line[..<colon]).trimmingCharacters(in: .whitespaces).lowercased()
            let value = String(line[line.index(after: colon)...])
                .trimmingCharacters(in: .whitespaces)
            if dict[name] == nil {
                dict[name] = value
            } else {
                // Preserve only the first occurrence — common for Received: et al.
            }
        }
        return dict
    }

    private static func unfold(_ text: String) -> [String] {
        var out: [String] = []
        var current = ""
        for raw in text.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(raw)
            if let first = line.first, first == " " || first == "\t" {
                current += " " + line.trimmingCharacters(in: .whitespaces)
            } else {
                if !current.isEmpty { out.append(current) }
                current = line
            }
        }
        if !current.isEmpty { out.append(current) }
        return out
    }

    // MARK: - Address list

    /// Parses an address list like `"Alice" <alice@x>, bob@y (Bob)`. Comments
    /// in parentheses and group syntax are tolerated but not preserved.
    static func parseAddressList(_ raw: String) -> [MailAddress] {
        let decoded = EncodedWord.decode(raw)
        var addrs: [MailAddress] = []
        var depth = 0
        var current = ""
        for ch in decoded {
            switch ch {
            case "<": depth += 1; current.append(ch)
            case ">": depth -= 1; current.append(ch)
            case "(": depth += 1; current.append(ch)
            case ")": depth -= 1; current.append(ch)
            case "," where depth == 0:
                if let addr = parseOneAddress(current) { addrs.append(addr) }
                current = ""
            default: current.append(ch)
            }
        }
        if !current.trimmingCharacters(in: .whitespaces).isEmpty,
           let addr = parseOneAddress(current) {
            addrs.append(addr)
        }
        return addrs
    }

    private static func parseOneAddress(_ raw: String) -> MailAddress? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        // "Display Name" <address>
        if let lt = trimmed.firstIndex(of: "<"), let gt = trimmed.lastIndex(of: ">"), lt < gt {
            let name = trimmed[..<lt].trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\"")))
            let address = String(trimmed[trimmed.index(after: lt)..<gt]).trimmingCharacters(in: .whitespaces)
            return MailAddress(name: name.isEmpty ? nil : name, address: address)
        }
        // bare address (possibly with trailing comment)
        let address = trimmed
            .split(separator: " ", maxSplits: 1)
            .first
            .map(String.init) ?? trimmed
        return MailAddress(name: nil, address: address)
    }

    // MARK: - Date parsing

    /// Try a set of common RFC 5322 + obsolete date formats and the system
    /// `DateFormatter`. Returns nil on hopeless input.
    static func parseDate(_ raw: String) -> Date? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let formats = [
            "EEE, d MMM yyyy HH:mm:ss Z",
            "d MMM yyyy HH:mm:ss Z",
            "EEE, d MMM yyyy HH:mm Z",
            "EEE, d MMM yyyy HH:mm:ss zzz",
            "yyyy-MM-dd'T'HH:mm:ssZ",
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        for f in formats {
            formatter.dateFormat = f
            if let d = formatter.date(from: cleaned) { return d }
        }
        return nil
    }

    // MARK: - Content-Type parsing

    struct ContentType: Equatable, Sendable {
        var type: String
        var subtype: String
        var params: [String: String]
    }

    static func parseContentType(_ raw: String) -> ContentType {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        let segments = trimmed.split(separator: ";")
        let head = segments.first.map(String.init) ?? "text/plain"
        let kv = segments.dropFirst()
        let typePair = head.split(separator: "/", maxSplits: 1).map { $0.lowercased() }
        let type = typePair.first ?? "text"
        let subtype = typePair.count > 1 ? typePair[1] : "plain"
        var params: [String: String] = [:]
        for seg in kv {
            let parts = seg.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            var v = parts[1]
            if v.hasPrefix("\""), v.hasSuffix("\""), v.count >= 2 {
                v = String(v.dropFirst().dropLast())
            }
            params[parts[0].lowercased()] = v
        }
        return ContentType(type: type, subtype: subtype, params: params)
    }

    // MARK: - MIME multipart splitting

    /// Splits `body` into parts using the given boundary. Per RFC 2046 §5.1.1
    /// the boundary appears as `--<boundary>` on its own line, and the message
    /// terminates with `--<boundary>--`.
    static func splitMultipart(body: Data, boundary: String) -> [MIMEPart] {
        guard !boundary.isEmpty else { return [] }
        let openMarker = "--" + boundary
        let closeMarker = "--" + boundary + "--"
        guard let text = String(data: body, encoding: .isoLatin1) else { return [] }

        var parts: [MIMEPart] = []
        let lines = text.replacingOccurrences(of: "\r\n", with: "\n").split(separator: "\n", omittingEmptySubsequences: false)
        var inPart = false
        var current: [String] = []
        for line in lines {
            let s = String(line)
            if s == openMarker {
                if inPart, let part = makePart(from: current.joined(separator: "\r\n")) {
                    parts.append(part)
                }
                current = []
                inPart = true
            } else if s == closeMarker {
                if inPart, let part = makePart(from: current.joined(separator: "\r\n")) {
                    parts.append(part)
                }
                inPart = false
                break
            } else if inPart {
                current.append(s)
            }
        }
        if inPart, let part = makePart(from: current.joined(separator: "\r\n")) {
            parts.append(part)
        }
        return parts
    }

    private static func makePart(from text: String) -> MIMEPart? {
        guard let data = text.data(using: .isoLatin1) else { return nil }
        guard let split = splitHeaderBody(data) else { return nil }
        let headers = (try? parseHeaders(split.header)) ?? [:]
        return MIMEPart(headers: headers, body: split.body)
    }

    // MARK: - MIME walking

    static func walk(parts: [MIMEPart], visitor: (MIMEPart) -> Void) {
        for part in parts {
            let ct = parseContentType(part.headers["content-type"] ?? "text/plain")
            if ct.type == "multipart" {
                let sub = splitMultipart(body: part.body, boundary: ct.params["boundary"] ?? "")
                walk(parts: sub, visitor: visitor)
            } else {
                visitor(part)
            }
        }
    }

    // MARK: - Part → plain/html/attachment

    static func appendPart(_ part: MIMEPart, plain: inout String, html: inout String?, attachments: inout [MailAttachment]) {
        let ct = parseContentType(part.headers["content-type"] ?? "text/plain")
        let cte = (part.headers["content-transfer-encoding"] ?? "7bit").lowercased()
        let disposition = (part.headers["content-disposition"] ?? "").lowercased()
        let decoded = decodeBody(part.body, transferEncoding: cte)

        let isAttachment = disposition.hasPrefix("attachment")
            || (ct.type != "text" && !disposition.hasPrefix("inline"))

        if isAttachment {
            let filename = extractFilename(disposition: disposition, contentType: part.headers["content-type"] ?? "")
            let contentID = part.headers["content-id"]?
                .trimmingCharacters(in: CharacterSet(charactersIn: "<>"))
            attachments.append(MailAttachment(
                filename: filename,
                mimeType: "\(ct.type)/\(ct.subtype)",
                contentID: contentID,
                data: decoded,
                inline: disposition.hasPrefix("inline")
            ))
            return
        }

        let charset = ct.params["charset"] ?? "utf-8"
        guard let text = String(data: decoded, encoding: encoding(for: charset)) else { return }

        if ct.type == "text" && ct.subtype == "html" {
            if html == nil {
                html = text
                if plain.isEmpty {
                    plain = HTMLToText.convert(text)
                }
            }
        } else if ct.type == "text" && ct.subtype == "plain" {
            if plain.isEmpty {
                plain = text
            }
        }
    }

    private static func extractFilename(disposition: String, contentType: String) -> String? {
        for source in [disposition, contentType] {
            let segs = source.split(separator: ";")
            for s in segs {
                let parts = s.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                guard parts.count == 2 else { continue }
                if parts[0].lowercased().hasPrefix("filename") || parts[0].lowercased().hasPrefix("name") {
                    var v = parts[1]
                    if v.hasPrefix("\""), v.hasSuffix("\""), v.count >= 2 {
                        v = String(v.dropFirst().dropLast())
                    }
                    return EncodedWord.decode(v)
                }
            }
        }
        return nil
    }

    // MARK: - Transfer encoding

    static func decodeBody(_ raw: Data, transferEncoding: String) -> Data {
        switch transferEncoding {
        case "base64":
            // Drop CRLF/whitespace and decode.
            let stripped = raw.filter { !($0 == 0x0D || $0 == 0x0A || $0 == 0x20 || $0 == 0x09) }
            return Data(base64Encoded: Data(stripped), options: [.ignoreUnknownCharacters]) ?? raw
        case "quoted-printable":
            return decodeQuotedPrintable(raw)
        case "7bit", "8bit", "binary", "":
            return raw
        default:
            return raw
        }
    }

    /// Quoted-printable for bodies (RFC 2045 §6.7). Differs from header Q in
    /// that `_` stays literal and `=<EOL>` denotes a soft line break.
    static func decodeQuotedPrintable(_ raw: Data) -> Data {
        var out = Data()
        out.reserveCapacity(raw.count)
        var i = raw.startIndex
        while i < raw.endIndex {
            let b = raw[i]
            if b == 0x3D { // '='
                let h1Index = raw.index(after: i)
                guard h1Index < raw.endIndex else { break }
                let h1 = raw[h1Index]
                if h1 == 0x0D || h1 == 0x0A {
                    // soft line break
                    i = h1Index
                    if h1 == 0x0D, raw.index(after: i) < raw.endIndex, raw[raw.index(after: i)] == 0x0A {
                        i = raw.index(after: i)
                    }
                    i = raw.index(after: i)
                    continue
                }
                let h2Index = raw.index(after: h1Index)
                guard h2Index < raw.endIndex else { break }
                let h2 = raw[h2Index]
                let hexString = String(UnicodeScalar(h1)) + String(UnicodeScalar(h2))
                if let byte = UInt8(hexString, radix: 16) {
                    out.append(byte)
                }
                i = raw.index(after: h2Index)
            } else {
                out.append(b)
                i = raw.index(after: i)
            }
        }
        return out
    }

    private static func encoding(for charset: String) -> String.Encoding {
        switch charset.lowercased() {
        case "utf-8", "utf8": return .utf8
        case "us-ascii", "ascii": return .ascii
        case "iso-8859-1", "latin1": return .isoLatin1
        case "windows-1252": return .windowsCP1252
        default: return .utf8
        }
    }
}

struct MIMEPart: Sendable, Equatable {
    var headers: [String: String]
    var body: Data
}
