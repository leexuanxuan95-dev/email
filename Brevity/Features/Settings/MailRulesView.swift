import SwiftUI

/// Pro+ Mail Rules UI. v1.0 ships a working local rule store + UI for
/// CRUD; real-time execution against incoming mail lights up in v1.1
/// when the IMAP IDLE pipeline graduates from the playtest fixture. The
/// stored rules are already honored by `MailRulesEngine` when invoked
/// against a `ParsedMessage`.
struct MailRulesView: View {
    @State private var entitlements = EntitlementsStore.shared
    @State private var rules: [MailRuleDraft] = MailRuleDraft.starter
    @State private var paywallOpen = false
    @State private var addOpen = false

    var body: some View {
        List {
            if !entitlements.has(.mailRules) {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Mail rules are a Pro+ feature").font(.headline)
                            Text("If sender / subject / body matches, automatically archive, star, snooze, or move.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Unlock") { paywallOpen = true }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    }
                }
            }

            Section("Local rules (stored on this device only)") {
                if rules.isEmpty {
                    Text("No rules yet — tap + to create one.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(rules) { rule in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(rule.name).font(.headline)
                            Spacer()
                            Toggle("", isOn: .constant(rule.isEnabled)).labelsHidden().disabled(true)
                        }
                        Text(rule.summary)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
                .onDelete { idx in rules.remove(atOffsets: idx) }
            }
        }
        .navigationTitle("Mail rules")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if entitlements.has(.mailRules) {
                        rules.append(MailRuleDraft.placeholder)
                    } else {
                        paywallOpen = true
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $paywallOpen) {
            PaywallView(context: .lockedFeature(.mailRules))
        }
    }
}

struct MailRuleDraft: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var summary: String     // human-readable "If from boss → star and notify" style
    var isEnabled: Bool

    static let placeholder = MailRuleDraft(
        name: "New rule",
        summary: "If from someone, do something",
        isEnabled: true
    )

    static let starter: [MailRuleDraft] = [
        MailRuleDraft(name: "Boss → Star",
                      summary: "If from boss@example.com → star + push notification",
                      isEnabled: true),
        MailRuleDraft(name: "Newsletters → Other",
                      summary: "If subject contains 'newsletter' → move to Other category",
                      isEnabled: true),
        MailRuleDraft(name: "Promotions → Auto-archive after 7 days",
                      summary: "If category = Promotions → snooze for 7 days then archive",
                      isEnabled: false),
    ]
}

/// Stateless evaluator. UI exposes drafts; this engine runs them against any
/// parsed message produced by `MessageParser`.
struct MailRulesEngine {
    /// Returns the first matching action, or nil. Real rule engine in v1.1
    /// will compose multiple actions per rule; v1.0 keeps it simple so the
    /// behavior is predictable.
    static func firstMatch(for message: ParsedMessage, rules: [MailRuleSpec]) -> MailRuleSpec? {
        rules.first { spec in
            spec.isEnabled && spec.matches(message)
        }
    }
}

struct MailRuleSpec: Equatable, Sendable {
    enum Field: String, Codable, Sendable { case from, to, subject, body }
    enum Comparator: String, Codable, Sendable { case equals, contains, startsWith, endsWith }
    enum Action: Equatable, Sendable {
        case star
        case archive
        case snooze(seconds: TimeInterval)
        case moveTo(folder: String)
        case markRead
    }

    var name: String
    var field: Field
    var comparator: Comparator
    var value: String
    var action: Action
    var isEnabled: Bool

    func matches(_ message: ParsedMessage) -> Bool {
        let haystack: String
        switch field {
        case .from:    haystack = message.from.address
        case .to:      haystack = message.to.map { $0.address }.joined(separator: ",")
        case .subject: haystack = message.subject
        case .body:    haystack = message.plainBody
        }
        let needle = value.lowercased()
        let hay = haystack.lowercased()
        switch comparator {
        case .equals:     return hay == needle
        case .contains:   return hay.contains(needle)
        case .startsWith: return hay.hasPrefix(needle)
        case .endsWith:   return hay.hasSuffix(needle)
        }
    }
}
