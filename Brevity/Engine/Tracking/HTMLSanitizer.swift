import Foundation

/// Pre-parser-stage tracking pixel removal. Walks the HTML, finds `<img src=>`
/// tags whose host matches a known tracker domain, and replaces the src with a
/// 1×1 transparent placeholder. Returns the sanitized HTML along with a count
/// of pixels removed.
///
/// This is the first line of defense; the WKWebView renderer adds a content
/// rule list as belt-and-suspenders for cases the parser misses (CSS
/// background images, `<picture>` srcset, etc.).
struct HTMLSanitizer {

    static let placeholderSrc = "data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIxIiBoZWlnaHQ9IjEiLz4="

    let list: TrackerDomainList

    init(list: TrackerDomainList = .bundled) {
        self.list = list
    }

    struct Result: Equatable {
        var html: String
        var pixelsBlocked: Int
    }

    func sanitize(_ html: String) -> Result {
        var output = ""
        var blocked = 0
        var i = html.startIndex
        while i < html.endIndex {
            if html[i] == "<" {
                let (token, end) = readTag(in: html, from: i)
                if token.lowercased().hasPrefix("<img") {
                    let (rewritten, didBlock) = rewriteImgTag(token)
                    output += rewritten
                    if didBlock { blocked += 1 }
                } else {
                    output += token
                }
                i = end
            } else {
                output.append(html[i])
                i = html.index(after: i)
            }
        }
        return Result(html: output, pixelsBlocked: blocked)
    }

    /// Returns the raw tag token (`<tag …>`) and the index after the closing
    /// `>`. If no closing `>` is found, returns the remaining string.
    private func readTag(in html: String, from start: String.Index) -> (token: String, end: String.Index) {
        if let end = html.range(of: ">", range: start..<html.endIndex) {
            let token = String(html[start..<end.upperBound])
            return (token, end.upperBound)
        }
        return (String(html[start...]), html.endIndex)
    }

    /// Detects tracker pixels by host of src or by 1×1 dimensions.
    private func rewriteImgTag(_ tag: String) -> (String, Bool) {
        guard let srcValue = attribute(named: "src", in: tag) else {
            return (tag, false)
        }
        var shouldBlock = false

        // 1) Host match
        if let url = URL(string: srcValue), list.isTracker(url: url) {
            shouldBlock = true
        }

        // 2) 1×1 or near-1×1 dimensions (universal tracking-pixel pattern)
        if !shouldBlock {
            let w = attribute(named: "width", in: tag).flatMap(Int.init) ?? -1
            let h = attribute(named: "height", in: tag).flatMap(Int.init) ?? -1
            if (w >= 0 && w <= 2) && (h >= 0 && h <= 2) {
                shouldBlock = true
            }
        }

        // 3) Image src ending in .gif with telltale tracking query keys
        if !shouldBlock, srcValue.lowercased().contains(".gif") {
            let lower = srcValue.lowercased()
            if lower.contains("open") || lower.contains("track") || lower.contains("pixel") || lower.contains("beacon") {
                shouldBlock = true
            }
        }

        guard shouldBlock else { return (tag, false) }

        let replaced = replaceAttribute(named: "src", with: Self.placeholderSrc, in: tag)
        return (replaced, true)
    }

    // MARK: - Tiny attribute reader/writer

    private func attribute(named name: String, in tag: String) -> String? {
        let lower = tag.lowercased()
        guard let nameRange = lower.range(of: "\(name)=") else { return nil }
        let after = tag.index(tag.startIndex, offsetBy: nameRange.upperBound.utf16Offset(in: lower))
        if after >= tag.endIndex { return nil }
        let first = tag[after]
        if first == "\"" || first == "'" {
            let quote = first
            if let endQuote = tag.range(of: String(quote), range: tag.index(after: after)..<tag.endIndex) {
                return String(tag[tag.index(after: after)..<endQuote.lowerBound])
            }
        } else {
            // Unquoted: read until whitespace or '>'
            var idx = after
            var value = ""
            while idx < tag.endIndex {
                let ch = tag[idx]
                if ch == " " || ch == ">" || ch == "/" { break }
                value.append(ch)
                idx = tag.index(after: idx)
            }
            return value.isEmpty ? nil : value
        }
        return nil
    }

    private func replaceAttribute(named name: String, with newValue: String, in tag: String) -> String {
        // Replace via case-insensitive prefix search, preserving the rest of
        // the tag (other attributes etc.). Quoted values only — falls back to
        // appending a new src attribute if the old src is unquoted.
        let lower = tag.lowercased()
        guard let nameRange = lower.range(of: "\(name)=") else {
            // No src found — extremely unlikely (we already matched), append it.
            var withSrc = tag
            withSrc.insert(contentsOf: " \(name)=\"\(newValue)\"", at: tag.index(before: tag.endIndex))
            return withSrc
        }

        let valueStart = tag.index(tag.startIndex, offsetBy: nameRange.upperBound.utf16Offset(in: lower))
        guard valueStart < tag.endIndex else { return tag }
        let first = tag[valueStart]
        var valueEndIndex = tag.endIndex
        if first == "\"" || first == "'" {
            let quote = first
            if let endQuote = tag.range(of: String(quote), range: tag.index(after: valueStart)..<tag.endIndex) {
                valueEndIndex = tag.index(after: endQuote.lowerBound)
            }
        } else {
            var idx = valueStart
            while idx < tag.endIndex, tag[idx] != " ", tag[idx] != ">", tag[idx] != "/" {
                idx = tag.index(after: idx)
            }
            valueEndIndex = idx
        }
        let prefix = String(tag[..<tag.index(tag.startIndex, offsetBy: nameRange.lowerBound.utf16Offset(in: lower))])
        let suffix = String(tag[valueEndIndex...])
        return "\(prefix)\(name)=\"\(newValue)\"\(suffix)"
    }
}
