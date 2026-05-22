import Foundation
import Observation
import StoreKit

/// Source of truth for whether the user has Pro / Pro+ access. Derived from
/// `StoreKitController.purchasedProductIDs` so a successful purchase, an
/// `AppStore.sync()` restore, or a transaction update from another device
/// flips entitlement automatically.
///
/// Tier resolution: highest-tier active product wins. So a user who upgrades
/// from Pro Monthly to Pro+ Annual via the in-group switch is immediately
/// recognized as Pro+ — no client-side bookkeeping.
@MainActor
@Observable
final class EntitlementsStore {
    static let shared = EntitlementsStore()

    enum Tier: String, Sendable, Comparable {
        case free, pro, proPlus

        static func < (lhs: Tier, rhs: Tier) -> Bool { ordinal(lhs) < ordinal(rhs) }

        private static func ordinal(_ t: Tier) -> Int {
            switch t { case .free: 0; case .pro: 1; case .proPlus: 2 }
        }
    }

    private(set) var tier: Tier = .free
    private(set) var isFreeTrialEligibleForPro: Bool = true
    private(set) var isFreeTrialEligibleForProPlus: Bool = true

    var isPro: Bool { tier >= .pro }
    var isProPlus: Bool { tier >= .proPlus }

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

    /// Free tier ships with one account fully usable. Pro raises to three;
    /// Pro+ is unlimited (capped at 99 for sanity — anyone managing 100
    /// inboxes has bigger problems).
    var accountLimit: Int {
        switch tier {
        case .free: 1
        case .pro: 3
        case .proPlus: 99
        }
    }

    /// Product IDs declared in `Products.storekit` and registered in App Store
    /// Connect at submission time. Source of truth lives here so the
    /// controller, paywall, and test suite all read the same list.
    static let productIDs: [String] = [
        "com.atrium.brevity.pro.monthly",
        "com.atrium.brevity.pro.annual",
        "com.atrium.brevity.proplus.monthly",
        "com.atrium.brevity.proplus.annual",
    ]

    static let proProductIDs: Set<String> = [
        "com.atrium.brevity.pro.monthly",
        "com.atrium.brevity.pro.annual",
    ]
    static let proPlusProductIDs: Set<String> = [
        "com.atrium.brevity.proplus.monthly",
        "com.atrium.brevity.proplus.annual",
    ]

    private init() {}

    /// Recompute `tier` from the StoreKit controller's purchased IDs. Called
    /// after every transaction update.
    func refresh(from purchasedIDs: Set<String>) {
        if !purchasedIDs.isDisjoint(with: Self.proPlusProductIDs) {
            tier = .proPlus
        } else if !purchasedIDs.isDisjoint(with: Self.proProductIDs) {
            tier = .pro
        } else {
            tier = .free
        }
    }

    /// Wire StoreKit eligibility flags from the StoreKit controller. Called
    /// once after first product load.
    func setTrialEligibility(pro: Bool, proPlus: Bool) {
        self.isFreeTrialEligibleForPro = pro
        self.isFreeTrialEligibleForProPlus = proPlus
    }

    #if DEBUG
    /// Phase-3 / preview override so the UI can be exercised without entering
    /// a sandbox purchase. Compiled out of Release builds.
    func setTierForPreview(_ tier: Tier) {
        self.tier = tier
    }
    #endif
}
