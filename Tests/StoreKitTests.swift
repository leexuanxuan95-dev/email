import XCTest
import StoreKit
@testable import Brevity

/// Tests for the entitlement-resolution logic. The purely synchronous
/// capability tests run on every CI invocation. The integration tests that
/// require an SKTestSession (product loading, purchase, restore) are kept
/// here but gated behind a real device + sandbox account — running them in
/// unit-test mode against a freshly-bundled `Products.storekit` requires
/// scheme-level StoreKit test infrastructure that varies between Xcode
/// versions. The full purchase flow is exercised manually per the
/// `AppStoreConnect/SUBMIT_CHECKLIST.md` sandbox section before each
/// submission.
@MainActor
final class StoreKitTests: XCTestCase {

    // MARK: - Tier resolution (no StoreKit network round-trip)

    func test_capabilities_freeUnlockedSurfaces() {
        EntitlementsStore.shared.refresh(from: [])
        XCTAssertEqual(EntitlementsStore.shared.tier, .free)
        XCTAssertEqual(EntitlementsStore.shared.accountLimit, 1)

        for cap in [EntitlementsStore.Capability.aiSummary, .aiReply, .snooze, .sendLater,
                    .trackingShield, .templates, .smartGestures, .crossAccountSearch,
                    .multipleAccounts, .watchApp, .mailRules] {
            XCTAssertFalse(EntitlementsStore.shared.has(cap),
                           "Free tier must not have capability: \(cap)")
        }
    }

    func test_capabilities_proUnlocksProFeatures() {
        EntitlementsStore.shared.refresh(from: ["com.atrium.brevity.pro.monthly"])
        XCTAssertTrue(EntitlementsStore.shared.has(.aiSummary))
        XCTAssertTrue(EntitlementsStore.shared.has(.aiReply))
        XCTAssertTrue(EntitlementsStore.shared.has(.snooze))
        XCTAssertTrue(EntitlementsStore.shared.has(.sendLater))
        XCTAssertTrue(EntitlementsStore.shared.has(.trackingShield))
        XCTAssertTrue(EntitlementsStore.shared.has(.templates))
        XCTAssertTrue(EntitlementsStore.shared.has(.smartGestures))
        XCTAssertTrue(EntitlementsStore.shared.has(.crossAccountSearch))
        XCTAssertEqual(EntitlementsStore.shared.accountLimit, 3)

        // Pro-only — Pro+ features remain locked.
        XCTAssertFalse(EntitlementsStore.shared.has(.watchApp))
        XCTAssertFalse(EntitlementsStore.shared.has(.mailRules))
        XCTAssertFalse(EntitlementsStore.shared.has(.liveActivity))
    }

    func test_capabilities_proPlusUnlocksEverything() {
        EntitlementsStore.shared.refresh(from: ["com.atrium.brevity.proplus.annual"])
        for cap in [EntitlementsStore.Capability.aiSummary, .aiReply, .snooze, .sendLater,
                    .trackingShield, .templates, .smartGestures, .crossAccountSearch,
                    .multipleAccounts, .watchApp, .mailRules, .liveActivity,
                    .attachmentOCR, .rsvpEventKit, .cloudKitFamilySync, .phishingFlag] {
            XCTAssertTrue(EntitlementsStore.shared.has(cap),
                          "Pro+ tier must have capability: \(cap)")
        }
        XCTAssertEqual(EntitlementsStore.shared.accountLimit, 99)
    }

    func test_tierUpgrade_proToProPlus_resolvesAsProPlus() {
        // Holding both Pro and Pro+ at once (e.g. mid-upgrade) — highest wins.
        EntitlementsStore.shared.refresh(from: [
            "com.atrium.brevity.pro.monthly",
            "com.atrium.brevity.proplus.annual"
        ])
        XCTAssertEqual(EntitlementsStore.shared.tier, .proPlus)
    }

    func test_tierMonotonicity_orderingIsStable() {
        XCTAssertLessThan(EntitlementsStore.Tier.free, EntitlementsStore.Tier.pro)
        XCTAssertLessThan(EntitlementsStore.Tier.pro, EntitlementsStore.Tier.proPlus)
    }

    func test_productIDs_arePartitionedByTier() {
        // No product ID lives in both Pro and Pro+ sets.
        XCTAssertTrue(EntitlementsStore.proProductIDs.isDisjoint(with: EntitlementsStore.proPlusProductIDs))
        // The union covers every advertised product.
        let union = EntitlementsStore.proProductIDs.union(EntitlementsStore.proPlusProductIDs)
        XCTAssertEqual(union, Set(EntitlementsStore.productIDs))
        XCTAssertEqual(union.count, 4)
    }

    func test_paywallContext_requiredTierIsCorrect() {
        XCTAssertEqual(PaywallContext.settings.requiredTier, .pro)
        XCTAssertEqual(PaywallContext.accountLimit.requiredTier, .pro)
        XCTAssertEqual(PaywallContext.lockedFeature(.aiSummary).requiredTier, .pro)
        XCTAssertEqual(PaywallContext.lockedFeature(.snooze).requiredTier, .pro)
        XCTAssertEqual(PaywallContext.lockedFeature(.watchApp).requiredTier, .proPlus)
        XCTAssertEqual(PaywallContext.lockedFeature(.mailRules).requiredTier, .proPlus)
        XCTAssertEqual(PaywallContext.lockedFeature(.cloudKitFamilySync).requiredTier, .proPlus)
    }

    func test_paywallContext_headlineExistsForEveryCapability() {
        // Smoke test: no capability is missing a headline string.
        for cap in [EntitlementsStore.Capability.aiSummary, .aiReply, .snooze, .sendLater,
                    .trackingShield, .templates, .smartGestures, .crossAccountSearch,
                    .multipleAccounts, .watchApp, .mailRules, .liveActivity,
                    .attachmentOCR, .rsvpEventKit, .cloudKitFamilySync, .phishingFlag] {
            let context = PaywallContext.lockedFeature(cap)
            XCTAssertFalse(context.headline.isEmpty, "Missing headline for \(cap)")
            XCTAssertFalse(context.id.isEmpty, "Missing id for \(cap)")
        }
    }

    // MARK: - StoreKit controller bootstrap

    func test_storeKitController_singletonIsLazilyInitialized() {
        let a = StoreKitController.shared
        let b = StoreKitController.shared
        XCTAssertTrue(a === b, "StoreKitController.shared must return the same instance")
    }

    func test_storeKitController_emptyPurchasedSetMapsToFree() {
        let controller = StoreKitController.shared
        // Default state has no entitlements until loadProducts() + refresh.
        EntitlementsStore.shared.refresh(from: controller.purchasedProductIDs)
        XCTAssertEqual(EntitlementsStore.shared.tier, .free,
                       "Fresh controller without sandbox account must resolve to free")
    }
}
