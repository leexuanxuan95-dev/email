import Foundation

/// RFC 2047 encoded-word decoder: `=?charset?encoding?text?=`
/// where encoding is `B` (Base64) or `Q` (quoted-printable).
///
/// Used to decode non-ASCII characters in headers like
/// `Subject: =?UTF-8?B?44GT44KT44Gr44Gh44Gv?=` (こんにちは).
///
/// Per RFC 2047 §6.2, consecutive encoded words separated only by whitespace
/// must concatenate without joining whitespace (so a multi-word Japanese
/// subject doesn't render with stray spaces between glyphs).
enum EncodedWord {

    /// Decode all encoded words inside a header value. Plain runs pass through
    /// unchanged. Unknown charsets and malformed encoded words fall through
    /// as-is rather than throwing so the rest of the message is still useable.
    static func decode(_ raw: String) -> String {
        var output = ""
        var scanner = Substring(raw)
        var lastWasEncoded = false

        while !scanner.isEmpty {
            if let range = scanner.range(of: "=?") {
                let prefix = String(scanner[scanner.startIndex..<range.lowerBound])
                // Whitespace between two encoded words: swallow per RFC 2047 §6.2.
                if !(lastWasEncoded && prefix.allSatisfy { $0.isWhitespace }) {
                    output += prefix
                }

                // Search for the terminating ?=
                let body = scanner[range.upperBound...]
                if let end = body.range(of: "?=") {
                    let token = String(body[body.startIndex..<end.lowerBound])
                    if let decoded = decodeWord(token) {
                        output += decoded
                        lastWasEncoded = true
                    } else {
                        // Malformed: emit the original `=?…?=` as literal.
                        output += "=?\(token)?="
                        lastWasEncoded = false
                    }
                    scanner = body[end.upperBound...]
                } else {
                    output += "=?" + body
                    scanner = ""
                }
            } else {
                output += scanner
                scanner = ""
            }
        }
        return output
    }

    /// Decode the body of one encoded word, i.e. `charset?encoding?text`.
    private static func decodeWord(_ token: String) -> String? {
        let parts = token.split(separator: "?", maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        let charset = String(parts[0]).lowercased()
        let encoding = String(parts[1]).uppercased()
        let text = String(parts[2])

        let encoding3 = encoding
        let bytes: Data?
        switch encoding3 {
        case "B":
            // Base64: tolerate missing padding (some MUAs emit unpadded).
            var padded = text
            let mod = padded.count % 4
            if mod != 0 { padded += String(repeating: "=", count: 4 - mod) }
            bytes = Data(base64Encoded: padded, options: [.ignoreUnknownCharacters])
        case "Q":
            bytes = decodeQ(text)
        default:
            bytes = nil
        }

        guard let bytes else { return nil }
        guard let encoding = charsetEncoding(forName: charset) else { return nil }
        return String(data: bytes, encoding: encoding)
    }

    /// Quoted-printable decoder for the Q-encoding variant used in headers.
    /// Underscore decodes to space (RFC 2047 §4.2).
    private static func decodeQ(_ input: String) -> Data {
        var out = Data()
        var iterator = input.unicodeScalars.makeIterator()
        while let scalar = iterator.next() {
            if scalar == "=" {
                guard let h1 = iterator.next(), let h2 = iterator.next() else { break }
                if let byte = UInt8(String(h1) + String(h2), radix: 16) {
                    out.append(byte)
                }
            } else if scalar == "_" {
                out.append(0x20)
            } else {
                let value = scalar.value
                if value < 0x80 {
                    out.append(UInt8(value))
                } else {
                    // Non-ASCII inside Q-encoded body is irregular but possible.
                    // Emit UTF-8 bytes so the decoder can still produce text.
                    let bytes = String(scalar).utf8
                    out.append(contentsOf: bytes)
                }
            }
        }
        return out
    }

    private static func charsetEncoding(forName name: String) -> String.Encoding? {
        switch name {
        case "utf-8", "utf8": return .utf8
        case "us-ascii", "ascii": return .ascii
        case "iso-8859-1", "latin1": return .isoLatin1
        case "iso-8859-2": return .isoLatin2
        case "windows-1252", "cp1252": return .windowsCP1252
        case "windows-1251": return .windowsCP1251
        case "gb2312", "gbk", "gb18030": return .init(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        case "shift_jis", "shift-jis", "sjis": return .shiftJIS
        case "iso-2022-jp": return .iso2022JP
        case "euc-jp": return .japaneseEUC
        case "big5": return .init(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.big5.rawValue)))
        case "ks_c_5601-1987", "euc-kr": return .init(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.EUC_KR.rawValue)))
        default: return nil
        }
    }
}
