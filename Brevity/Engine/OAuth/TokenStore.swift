import Foundation
import Security

/// Keychain-backed storage for OAuth refresh + access tokens and IMAP/SMTP
/// passwords. Each entry is keyed by `(service, account)` where service is
/// `com.atrium.brevity.<oauth|imap-pw|smtp-pw>` and account is the user's
/// email address.
///
/// Items use `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` — available
/// to background tasks once the device has been unlocked since boot, but not
/// in iCloud Keychain (we never want OAuth tokens or app passwords leaving
/// the device).
struct TokenStore {

    enum StoreError: Error, Equatable {
        case osError(OSStatus)
        case notFound
        case malformedItem
    }

    enum Service: String {
        case gmailOAuth = "com.atrium.brevity.oauth.gmail"
        case outlookOAuth = "com.atrium.brevity.oauth.outlook"
        case imapPassword = "com.atrium.brevity.imap"
        case smtpPassword = "com.atrium.brevity.smtp"
    }

    static func save(service: Service, account: String, payload: Data) throws {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        // Delete any existing
        SecItemDelete(query as CFDictionary)
        query[kSecValueData as String] = payload
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw StoreError.osError(status) }
    }

    static func load(service: Service, account: String) throws -> Data {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { throw StoreError.notFound }
        guard status == errSecSuccess, let data = item as? Data else {
            throw StoreError.osError(status)
        }
        return data
    }

    static func delete(service: Service, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Strongly-typed helpers

    static func saveOAuth(_ tokens: OAuthTokens, account: String, service: Service) throws {
        let data = try JSONEncoder().encode(tokens)
        try save(service: service, account: account, payload: data)
    }

    static func loadOAuth(account: String, service: Service) throws -> OAuthTokens {
        let data = try load(service: service, account: account)
        return try JSONDecoder().decode(OAuthTokens.self, from: data)
    }
}

/// OAuth token envelope persisted to the Keychain.
struct OAuthTokens: Codable, Equatable, Sendable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var tokenType: String

    var isExpired: Bool {
        Date() >= expiresAt.addingTimeInterval(-60) // refresh 60s before expiry
    }
}
