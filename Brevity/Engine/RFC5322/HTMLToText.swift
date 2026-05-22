import Foundation

/// Lightweight HTML→plaintext converter used when an email is HTML-only and we
/// still need a plain-text representation for previews, AI summarization, and
/// classifier embeddings.
///
/// This is a deliberate non-renderer: it strips scripts/styles, collapses
/// block-level tags to line breaks, and decodes the most common entities. For
/// rich rendering (the actual mail viewer), the app uses WKWebView with a
/// content-rule list — this helper only feeds non-rendering code paths.
enum HTMLToText {

    static func convert(_ html: String) -> String {
        var s = html

        // Strip <script>...</script> and <style>...</style>
        s = stripBlocks(s, opening: "<script", closing: "</script>")
        s = stripBlocks(s, opening: "<style", closing: "</style>")
        s = stripBlocks(s, opening: "<!--", closing: "-->")

        // Normalize <br> and <p> to newlines
        s = s.replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
        s = s.replacingOccurrences(of: "<br/>", with: "\n", options: .caseInsensitive)
        s = s.replacingOccurrences(of: "<br />", with: "\n", options: .caseInsensitive)
        for block in ["</p>", "</div>", "</li>", "</tr>", "</h1>", "</h2>", "</h3>", "</h4>", "</h5>", "</h6>"] {
            s = s.replacingOccurrences(of: block, with: "\n", options: .caseInsensitive)
        }

        // Strip remaining tags
        s = stripTags(s)

        // Decode common entities
        s = decodeEntities(s)

        // Collapse runs of whitespace, keep newlines
        s = collapseWhitespace(s)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripBlocks(_ input: String, opening: String, closing: String) -> String {
        var s = input
        while let open = s.range(of: opening, options: .caseInsensitive) {
            if let close = s.range(of: closing, options: .caseInsensitive, range: open.upperBound..<s.endIndex) {
                s.removeSubrange(open.lowerBound..<close.upperBound)
            } else {
                s.removeSubrange(open.lowerBound..<s.endIndex)
                break
            }
        }
        return s
    }

    private static func stripTags(_ input: String) -> String {
        var out = ""
        out.reserveCapacity(input.count)
        var inTag = false
        for ch in input {
            if ch == "<" { inTag = true; continue }
            if ch == ">" { inTag = false; continue }
            if !inTag { out.append(ch) }
        }
        return out
    }

    private static func decodeEntities(_ input: String) -> String {
        let table: [String: String] = [
            "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&apos;": "'",
            "&nbsp;": " ", "&hellip;": "…", "&mdash;": "—", "&ndash;": "–",
            "&laquo;": "«", "&raquo;": "»", "&copy;": "©", "&reg;": "®", "&trade;": "™",
            "&rsquo;": "'", "&lsquo;": "'", "&rdquo;": "\"", "&ldquo;": "\"",
            "&bull;": "•", "&middot;": "·", "&ldots;": "…",
        ]
        var s = input
        for (k, v) in table { s = s.replacingOccurrences(of: k, with: v) }

        // Numeric entities: &#NNNN; and &#xHHHH;
        s = replaceNumericEntities(in: s)
        return s
    }

    private static func replaceNumericEntities(in input: String) -> String {
        var out = ""
        var iter = input.makeIterator()
        while let ch = iter.next() {
            if ch == "&" {
                var buf = "&"
                var inner = ""
                var seenSemi = false
                while let c = iter.next() {
                    buf.append(c)
                    if c == ";" { seenSemi = true; break }
                    inner.append(c)
                    if buf.count > 10 { break }
                }
                if seenSemi, inner.hasPrefix("#") {
                    let value: Int?
                    if inner.hasPrefix("#x") || inner.hasPrefix("#X") {
                        value = Int(inner.dropFirst(2), radix: 16)
                    } else {
                        value = Int(inner.dropFirst())
                    }
                    if let v = value, let scalar = Unicode.Scalar(v) {
                        out.append(Character(scalar))
                    } else {
                        out.append(buf)
                    }
                } else {
                    out.append(buf)
                }
            } else {
                out.append(ch)
            }
        }
        return out
    }

    private static func collapseWhitespace(_ input: String) -> String {
        var out = ""
        out.reserveCapacity(input.count)
        var lastWasSpace = false
        var lastWasNewline = false
        for ch in input {
            if ch == "\n" {
                if !lastWasNewline { out.append("\n") }
                lastWasNewline = true
                lastWasSpace = false
            } else if ch == " " || ch == "\t" {
                if !lastWasSpace && !lastWasNewline { out.append(" ") }
                lastWasSpace = true
            } else {
                out.append(ch)
                lastWasSpace = false
                lastWasNewline = false
            }
        }
        return out
    }
}
