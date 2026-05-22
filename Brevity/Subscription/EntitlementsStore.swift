import Foundation
import Observation
import StoreKit

/// Source of truth for whether the user has Pro / Pro+ access. Phase 3 ships a
/// stub: defaults to free, with a debug-only override for the paywall preview.
/// Phase 4 wires this to `StoreKitController` and StoreKit 2 transaction
/// updates.
@MainActor
@Observable
final class EntitlementsStore {
    static let shared = EntitlementsStore()

    /// Subscription tier hierarchy: free < pro < proPlus.
    enum Tier: String, Sendable, Comparable {
        case free, pro, proPlus

        static func < (lhs: Tier, rhs: Tier) -> Bool {
            ordinal(lhs) < ordinal(rhs)
        }
        private static func ordinal(_ t: Tier) -> Int {
            switch t {
            case .free: 0
            case .pro: 1
            case .proPlus: 2
            }
        }
    }

    private(set) var tier: Tier = .free
    private(set) var isFreeTrialEligibleForPro: Bool = true
    private(set) var isFreeTrialEligibleForProPlus: Bool = true

    var isPro: Bool { tier >= .pro }
    var isProPlus: Bool { tier >= .proPlus }

    /// Capability gates — Inbox checks `entitlements.has(.aiSummary)`, which
    /// keeps the feature → tier mapping in one place. Phase 4 will validate
    /// against StoreKit purchasedSubscriptions; for Phase 3 the in-memory tier
    /// is enough to wire the UI gates.
    enum Capability {
        case multipleAccounts
        case aiSummary
        case aiReply
        case snooze
        case sendLater
        case trackingShield
        case templates
        case smartGestures
        case crossAccountSearch
        case watchApp
        case mailRules
        case liveActivity
        case attachmentOCR
        case rsvpEventKit
        case cloudKitFamilySync
        case phishingFlag
    }

    func has(_ capability: Capability) -> Bool {
        switch capability {
        case .multipleAccounts, .aiSummary, .aiReply, .snooze, .sendLater,
             .trackingShield, .templates, .smartGestures, .crossAccountSearch:
            return isPro
        case .watchApp, .mailRules, .liveActivity, .attachmentOCR,
             .rsvpEventKit, .cloudKitFamilySync, .phishingFlag:
            return isProPlus
        }
    }

    /// Free-tier mail-account limit (BRIEF anti-watermark: one fully usable account).
    var accountLimit: Int {
        switch tier {
        case .free: 1
        case .pro: 3
        case .proPlus: 99
        }
    }

    private init() {}

    #if DEBUG
    /// Phase-3 / preview test hook so the UI can be exercised at each tier
    /// without going through StoreKit sandbox.
    func setTierForPreview(_ tier: Tier) {
        self.tier = tier
    }
    #endif

    // Phase 4 will populate these from StoreKit transaction listeners.
    static let productIDs: [String] = [
        "com.atrium.brevity.pro.monthly",
        "com.atrium.brevity.pro.annual",
        "com.atrium.brevity.proplus.monthly",
        "com.atrium.brevity.proplus.annual",
    ]
}
