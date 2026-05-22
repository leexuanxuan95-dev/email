import Foundation

/// Loads + queries the bundled tracker domain list. The list ships embedded
/// in the app bundle so v1.0 is fully usable offline; refreshes go through
/// App Store updates, never via a runtime URLSession to our server (BRIEF
/// §1.2 — no backend).
struct TrackerDomainList: Sendable {

    /// One entry from the JSON list (we store the bare set for O(1) lookup).
    private let domains: Set<String>
    let version: String

    /// Brevity-published bundled list. Loaded once at app launch.
    static let bundled: TrackerDomainList = {
        guard let url = Bundle.main.url(forResource: "TrackerDomains", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? TrackerDomainList(data: data) else {
            return TrackerDomainList(domains: [], version: "0")
        }
        return list
    }()

    init(domains: Set<String>, version: String) {
        self.domains = domains
        self.version = version
    }

    init(data: Data) throws {
        struct Payload: Decodable {
            let version: String
            let domains: [String]
        }
        let decoded = try JSONDecoder().decode(Payload.self, from: data)
        self.version = decoded.version
        self.domains = Set(decoded.domains.map { $0.lowercased() })
    }

    /// Returns true if the given URL's host matches a known tracker domain.
    /// Matches against both exact host and any parent domain ("track.foo.com"
    /// matches a list entry "foo.com").
    func isTracker(url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return isTracker(host: host) || isPixelHeuristic(url: url, host: host)
    }

    func isTracker(host: String) -> Bool {
        var probe = host
        while !probe.isEmpty {
            if domains.contains(probe) { return true }
            if let dot = probe.firstIndex(of: ".") {
                probe = String(probe[probe.index(after: dot)...])
            } else {
                break
            }
        }
        return false
    }

    /// Heuristic for unlisted trackers: 1×1 or invisible-named pixels.
    /// Catches generic /pixel, /open, /track URLs not in our domain list.
    private func isPixelHeuristic(url: URL, host: String) -> Bool {
        let path = url.path.lowercased()
        let pixelPaths = ["/pixel", "/open", "/track", "/beacon", "/spy", "/tracking", "/email-open", "/r/"]
        for p in pixelPaths {
            if path.contains(p) { return true }
        }
        let query = url.query?.lowercased() ?? ""
        if query.contains("utm_") && (path.hasSuffix(".gif") || path.hasSuffix(".png")) { return true }
        return false
    }

    var count: Int { domains.count }
}
