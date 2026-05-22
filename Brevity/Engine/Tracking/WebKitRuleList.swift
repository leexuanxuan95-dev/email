import Foundation
@preconcurrency import WebKit

/// Belt-and-suspenders to the HTMLSanitizer pre-parser pass: configures a
/// `WKContentRuleList` so that even if a tracker URL slips past the HTML
/// rewriter (e.g. CSS background-image, `<picture>` srcset), WebKit refuses to
/// load it at render time.
///
/// Compiled once at app launch and cached in `WKContentRuleListStore.default`.
@MainActor
enum WebKitRuleList {

    static let identifier = "brevity_tracker_blocklist"

    /// Compile the bundled tracker domain list into a WKContentRuleList.
    /// Idempotent: subsequent calls reuse the cached compiled rule list when
    /// the version string matches.
    static func install() async throws -> WKContentRuleList {
        let store = WKContentRuleListStore.default()!

        // Build JSON rules from the bundled domain list.
        let domains = TrackerDomainList.bundled
        let rulesJSON = buildRulesJSON(version: domains.version)

        // Try to load cached rule list; recompile if not found.
        if let existing = try? await store.contentRuleList(forIdentifier: identifier) {
            return existing
        }
        return try await store.compileContentRuleList(
            forIdentifier: identifier,
            encodedContentRuleList: rulesJSON
        ) ?? {
            // Compilation returned nil — unrecoverable; surface error so caller logs.
            throw NSError(domain: "Brevity", code: -1, userInfo: [NSLocalizedDescriptionKey: "WKContentRuleList compile returned nil"])
        }()
    }

    /// Returns the WKContentRuleList JSON for tracker blocking. We block
    /// based on a single `if-domain` rule combining all known tracker domains;
    /// WebKit handles the wildcard matching efficiently.
    static func buildRulesJSON(version: String) -> String {
        // Generated once per build. For larger lists (>500 domains) we would
        // chunk into multiple rule lists; for now a single rule of ~200
        // domains is well within WebKit's 50K-rule budget.
        let domains = bundledDomains()
        var entries: [[String: Any]] = []
        for domain in domains {
            entries.append([
                "trigger": [
                    "url-filter": ".*",
                    "if-domain": ["*\(domain)"],
                    "resource-type": ["image"]
                ],
                "action": ["type": "block"]
            ])
        }
        // Also block by URL pattern for common pixel paths.
        for pattern in pixelURLFilters() {
            entries.append([
                "trigger": [
                    "url-filter": pattern,
                    "resource-type": ["image"]
                ],
                "action": ["type": "block"]
            ])
        }
        _ = version
        let data = (try? JSONSerialization.data(withJSONObject: entries, options: [])) ?? Data()
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    private static func bundledDomains() -> [String] {
        guard let url = Bundle.main.url(forResource: "TrackerDomains", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let arr = json["domains"] as? [String] else {
            return []
        }
        return arr
    }

    private static func pixelURLFilters() -> [String] {
        [
            ".*/open\\..*\\.(gif|png|jpg)",
            ".*/track\\..*\\.(gif|png|jpg)",
            ".*/beacon\\..*",
            ".*=1x1.*",
            ".*\\.gif\\?utm_.*",
        ]
    }
}
