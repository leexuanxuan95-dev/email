import Foundation
import Observation

/// In-memory store of decoded `DemoEmails.json`. Active when `--review-mode` is
/// set OR a Phase 3 playtest user hasn't added any real accounts yet. Lets the
/// reviewer (and us) exercise every UI surface without OAuth / IMAP.
///
/// Real mail (post-Phase-4) lives in SwiftData + `.eml` files on disk; this
/// store is the demo-only equivalent that produces the same `DemoMessage`
/// shape the UI binds to.
@MainActor
@Observable
final class DemoMessageStore {
    static let shared = DemoMessageStore()

    private(set) var messages: [DemoMessage] = []
    private(set) var folders: [String] = ["Inbox", "Starred", "Snoozed", "Sent", "Archive"]
    private(set) var selectedFolder: String = "Inbox"

    private init() {
        loadFromBundle()
    }

    private func loadFromBundle() {
        guard let url = Bundle.main.url(forResource: "DemoEmails", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            messages = []
            return
        }
        do {
            let decoded = try JSONDecoder().decode(DemoEmailsPayload.self, from: data)
            messages = decoded.messages
        } catch {
            // Fail silently — DemoMessageStore is a non-critical preview path.
            messages = []
        }
    }

    var unreadCount: Int {
        messages.filter { !$0.isRead }.count
    }

    func markRead(_ id: String) {
        guard let idx = messages.firstIndex(where: { $0.messageID == id }) else { return }
        messages[idx].isRead = true
    }

    func toggleStarred(_ id: String) {
        guard let idx = messages.firstIndex(where: { $0.messageID == id }) else { return }
        messages[idx].isStarred.toggle()
    }

    func archive(_ id: String) {
        messages.removeAll { $0.messageID == id }
    }

    func snooze(_ id: String, until: Date) {
        guard let idx = messages.firstIndex(where: { $0.messageID == id }) else { return }
        messages[idx].snoozedUntil = until
    }

    func search(_ query: String) -> [DemoMessage] {
        guard !query.isEmpty else { return messages }
        let q = query.lowercased()
        return messages.filter {
            $0.subject.lowercased().contains(q)
                || $0.plainBody.lowercased().contains(q)
                || $0.from.address.lowercased().contains(q)
                || ($0.from.name?.lowercased().contains(q) ?? false)
        }
    }
}

/// Wire format from `DemoEmails.json`.
struct DemoEmailsPayload: Decodable, Sendable {
    let version: String
    let messages: [DemoMessage]
}

struct DemoMessage: Decodable, Identifiable, Sendable, Equatable {
    var uid: Int
    var messageID: String
    var from: DemoAddress
    var to: [DemoAddress]
    var subject: String
    var date: Date
    var category: MailCategory
    var isRead: Bool
    var isStarred: Bool
    var trackingPixels: Int
    var plainBody: String
    var htmlBody: String?
    var hasICS: Bool?
    var oversized: Bool?

    var id: String { messageID }

    private enum CodingKeys: String, CodingKey {
        case uid, messageID, from, to, subject, date, category
        case isRead, isStarred, trackingPixels
        case plainBody, htmlBody, hasICS, oversized
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.uid = try c.decode(Int.self, forKey: .uid)
        self.messageID = try c.decode(String.self, forKey: .messageID)
        self.from = try c.decode(DemoAddress.self, forKey: .from)
        self.to = try c.decode([DemoAddress].self, forKey: .to)
        self.subject = try c.decode(String.self, forKey: .subject)
        let raw = try c.decode(String.self, forKey: .date)
        self.date = ISO8601DateFormatter().date(from: raw) ?? Date()
        let cat = try c.decode(String.self, forKey: .category)
        self.category = MailCategory(rawValue: cat) ?? .other
        self.isRead = try c.decode(Bool.self, forKey: .isRead)
        self.isStarred = try c.decode(Bool.self, forKey: .isStarred)
        self.trackingPixels = try c.decode(Int.self, forKey: .trackingPixels)
        self.plainBody = try c.decode(String.self, forKey: .plainBody)
        self.htmlBody = try? c.decode(String.self, forKey: .htmlBody)
        self.hasICS = try? c.decode(Bool.self, forKey: .hasICS)
        self.oversized = try? c.decode(Bool.self, forKey: .oversized)
    }

    // Mutable helpers
    var snoozedUntil: Date?
}

struct DemoAddress: Codable, Sendable, Equatable {
    var name: String?
    var address: String
}
