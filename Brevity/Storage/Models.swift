import Foundation
import SwiftData

// MARK: - Mail account

@Model
final class MailAccountModel {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var emailAddress: String
    var providerRaw: String
    var imapHost: String
    var imapPort: Int
    var smtpHost: String
    var smtpPort: Int
    var oauthTokenIdentifier: String?
    var passwordIdentifier: String?
    var signature: String?
    var colorHex: String
    var aliases: [String]
    var isEnabled: Bool
    var lastSyncedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        displayName: String,
        emailAddress: String,
        provider: MailProvider,
        imapHost: String,
        imapPort: Int = 993,
        smtpHost: String,
        smtpPort: Int = 587,
        oauthTokenIdentifier: String? = nil,
        passwordIdentifier: String? = nil,
        colorHex: String = "#3A3F73",
        aliases: [String] = [],
        isEnabled: Bool = true
    ) {
        self.id = id
        self.displayName = displayName
        self.emailAddress = emailAddress
        self.providerRaw = provider.rawValue
        self.imapHost = imapHost
        self.imapPort = imapPort
        self.smtpHost = smtpHost
        self.smtpPort = smtpPort
        self.oauthTokenIdentifier = oauthTokenIdentifier
        self.passwordIdentifier = passwordIdentifier
        self.colorHex = colorHex
        self.aliases = aliases
        self.isEnabled = isEnabled
        self.createdAt = Date()
    }

    var provider: MailProvider {
        MailProvider(rawValue: providerRaw) ?? .imap
    }
}

enum MailProvider: String, Codable, CaseIterable, Sendable {
    case gmail, icloud, outlook, office365, yahoo, imap

    var defaultIMAPHost: String {
        switch self {
        case .gmail: "imap.gmail.com"
        case .icloud: "imap.mail.me.com"
        case .outlook, .office365: "outlook.office365.com"
        case .yahoo: "imap.mail.yahoo.com"
        case .imap: ""
        }
    }

    var defaultSMTPHost: String {
        switch self {
        case .gmail: "smtp.gmail.com"
        case .icloud: "smtp.mail.me.com"
        case .outlook, .office365: "smtp.office365.com"
        case .yahoo: "smtp.mail.yahoo.com"
        case .imap: ""
        }
    }

    var usesOAuth: Bool {
        self == .gmail || self == .outlook || self == .office365
    }
}

// MARK: - Mail message cache (headers + metadata only — body is on disk)

@Model
final class MailMessageCache {
    @Attribute(.unique) var id: UUID
    var accountID: UUID
    var folderName: String
    var uid: Int                       // IMAP UID — stable per (account, folder)
    var messageID: String              // RFC 5322 Message-ID — globally unique
    var threadID: String?
    var subject: String
    var fromName: String?
    var fromAddress: String
    var toAddresses: [String]
    var ccAddresses: [String]
    var date: Date
    var bodyPreview: String            // first 500 chars of decoded text
    var bodyRelativePath: String?      // relative to App Group container Mail/
    var isRead: Bool
    var isStarred: Bool
    var hasAttachments: Bool
    var aiSummary: String?
    var aiCategoryRaw: String?
    var trackingPixelsBlocked: Int
    var snoozedUntil: Date?

    init(
        id: UUID = UUID(),
        accountID: UUID,
        folderName: String,
        uid: Int,
        messageID: String,
        subject: String,
        fromAddress: String,
        date: Date,
        bodyPreview: String,
        isRead: Bool = false
    ) {
        self.id = id
        self.accountID = accountID
        self.folderName = folderName
        self.uid = uid
        self.messageID = messageID
        self.threadID = nil
        self.subject = subject
        self.fromName = nil
        self.fromAddress = fromAddress
        self.toAddresses = []
        self.ccAddresses = []
        self.date = date
        self.bodyPreview = bodyPreview
        self.bodyRelativePath = nil
        self.isRead = isRead
        self.isStarred = false
        self.hasAttachments = false
        self.aiSummary = nil
        self.aiCategoryRaw = nil
        self.trackingPixelsBlocked = 0
        self.snoozedUntil = nil
    }

    var aiCategory: MailCategory? {
        get { aiCategoryRaw.flatMap(MailCategory.init(rawValue:)) }
        set { aiCategoryRaw = newValue?.rawValue }
    }
}

enum MailCategory: String, Codable, CaseIterable, Sendable {
    case communication, notification, promotion, receipt, travel, social, other

    var displayName: String {
        switch self {
        case .communication: "Communication"
        case .notification: "Notifications"
        case .promotion: "Promotions"
        case .receipt: "Receipts"
        case .travel: "Travel"
        case .social: "Social"
        case .other: "Other"
        }
    }
}

// MARK: - Snooze queue

@Model
final class SnoozeQueueItem {
    @Attribute(.unique) var id: UUID
    var messageCacheID: UUID
    var snoozedAt: Date
    var wakeAt: Date
    var deliveryStatusRaw: String

    init(messageCacheID: UUID, wakeAt: Date) {
        self.id = UUID()
        self.messageCacheID = messageCacheID
        self.snoozedAt = Date()
        self.wakeAt = wakeAt
        self.deliveryStatusRaw = SnoozeStatus.pending.rawValue
    }

    var deliveryStatus: SnoozeStatus {
        get { SnoozeStatus(rawValue: deliveryStatusRaw) ?? .pending }
        set { deliveryStatusRaw = newValue.rawValue }
    }
}

enum SnoozeStatus: String, Codable, Sendable {
    case pending, delivered, failed, cancelled
}

// MARK: - Send Later queue

@Model
final class SendLaterQueueItem {
    @Attribute(.unique) var id: UUID
    var accountID: UUID
    var draftRelativePath: String      // App Group/Outbox/{id}.eml
    var scheduledAt: Date
    var statusRaw: String
    var lastAttemptAt: Date?
    var lastError: String?
    var attemptCount: Int

    init(accountID: UUID, draftRelativePath: String, scheduledAt: Date) {
        self.id = UUID()
        self.accountID = accountID
        self.draftRelativePath = draftRelativePath
        self.scheduledAt = scheduledAt
        self.statusRaw = SendStatus.pending.rawValue
        self.lastAttemptAt = nil
        self.lastError = nil
        self.attemptCount = 0
    }

    var status: SendStatus {
        get { SendStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }
}

enum SendStatus: String, Codable, Sendable {
    case pending, sending, sent, failed
}

// MARK: - Mail template (Pro+)

@Model
final class MailTemplate {
    @Attribute(.unique) var id: UUID
    var name: String
    var subject: String?
    var body: String                   // may contain {{var}} placeholders
    var shortcut: String?              // e.g. "/intro"
    var createdAt: Date

    init(name: String, subject: String? = nil, body: String, shortcut: String? = nil) {
        self.id = UUID()
        self.name = name
        self.subject = subject
        self.body = body
        self.shortcut = shortcut
        self.createdAt = Date()
    }
}

// MARK: - Mail rule (Pro+)

@Model
final class MailRule {
    @Attribute(.unique) var id: UUID
    var name: String
    var conditionsJSON: String          // encoded [MailRuleCondition]
    var actionRaw: String
    var actionParam: String?
    var isEnabled: Bool
    var order: Int

    init(name: String, conditions: [MailRuleCondition], action: MailRuleAction, order: Int) {
        self.id = UUID()
        self.name = name
        if let data = try? JSONEncoder().encode(conditions),
           let json = String(data: data, encoding: .utf8) {
            self.conditionsJSON = json
        } else {
            self.conditionsJSON = "[]"
        }
        self.actionRaw = action.kind.rawValue
        self.actionParam = action.parameter
        self.isEnabled = true
        self.order = order
    }
}

struct MailRuleCondition: Codable, Equatable, Sendable {
    enum Field: String, Codable, Sendable { case from, to, subject, bodyContains, folder }
    enum Comparator: String, Codable, Sendable { case equals, contains, startsWith, endsWith, regex }
    var field: Field
    var comparator: Comparator
    var value: String
}

struct MailRuleAction: Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case moveToFolder, markRead, markStarred, archive, delete, snooze, forward
    }
    var kind: Kind
    var parameter: String?       // folder name, snooze ISO duration, forward address, etc.
}
