import Foundation
import Contacts

/// Pulls a sender's display name + initials from the user's Contacts when an
/// inbox row's "From:" address matches. Pure read access — Brevity never
/// writes to or syncs Contacts, never exfiltrates them. The `Contacts`
/// framework call is gated behind the `NSContactsUsageDescription` prompt
/// declared in Info.plist.
///
/// Multiple email addresses on the same Contact merge into one canonical
/// person, so a thread that hops between `alice@work.com` and
/// `alice@personal.com` shows as one sender ("Alice Chen") rather than two.
@MainActor
final class ContactAggregator {

    static let shared = ContactAggregator()

    private let store = CNContactStore()
    private var cache: [String: ContactSummary] = [:]
    private var didLoad = false

    private init() {}

    struct ContactSummary: Equatable, Sendable {
        var displayName: String
        var initial: String
        var allAddresses: [String]   // canonicalized lowercase
    }

    /// Returns a populated summary if Contacts permission has been granted
    /// AND the email address matches a known contact. Returns nil otherwise —
    /// callers fall back to the From: header.
    func summary(for email: String) -> ContactSummary? {
        let key = email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        return cache[key]
    }

    /// Loads contacts into the in-memory cache. Cheap: one batch fetch keyed
    /// by emails-only descriptors. Called lazily on first inbox render.
    func loadIfAuthorized() async {
        guard !didLoad else { return }
        let status = CNContactStore.authorizationStatus(for: .contacts)
        guard status == .authorized else { return }
        didLoad = true

        let keys: [any CNKeyDescriptor] = [
            CNContactGivenNameKey as any CNKeyDescriptor,
            CNContactFamilyNameKey as any CNKeyDescriptor,
            CNContactOrganizationNameKey as any CNKeyDescriptor,
            CNContactEmailAddressesKey as any CNKeyDescriptor,
        ]
        let request = CNContactFetchRequest(keysToFetch: keys)
        request.mutableObjects = false
        request.sortOrder = .none

        do {
            try store.enumerateContacts(with: request) { [weak self] contact, _ in
                guard let self else { return }
                let name = Self.displayName(for: contact)
                let initial = Self.initial(from: name)
                let addresses = contact.emailAddresses
                    .map { ($0.value as String).lowercased() }
                    .filter { !$0.isEmpty }
                let summary = ContactSummary(displayName: name, initial: initial, allAddresses: addresses)
                for addr in addresses {
                    self.cache[addr] = summary
                }
            }
        } catch {
            // No-op: lack of contacts is fine, we just fall back to email
            // header display.
        }
    }

    /// Request Contacts permission. Apple's `requestAccess(for:)` is the only
    /// prompt mechanism; we surface it from the Accounts settings screen.
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await store.requestAccess(for: .contacts)
            if granted { await loadIfAuthorized() }
            return granted
        } catch {
            return false
        }
    }

    private static func displayName(for contact: CNContact) -> String {
        let composite = CNContactFormatter.string(from: contact, style: .fullName) ?? ""
        if !composite.isEmpty { return composite }
        return contact.organizationName.isEmpty ? "Unknown" : contact.organizationName
    }

    private static func initial(from name: String) -> String {
        name.first.map { String($0).uppercased() } ?? "?"
    }
}
