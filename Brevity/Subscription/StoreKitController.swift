import Foundation
import StoreKit
import Observation
import UIKit

/// Async / StoreKit-2 controller. Loads the 4 subscription products on launch,
/// owns the `Transaction.updates` listener, and exposes
/// `purchase(_:)` / `restore()` / `manageSubscriptions()` for the paywall.
///
/// Pure StoreKit 2 — no third-party billing SDK. Receipt validation is
/// performed by Apple before the transaction is delivered to us, and we
/// re-verify locally via JWS to defend against jailbroken devices that
/// might inject forged Transaction payloads.
@MainActor
@Observable
final class StoreKitController {
    static let shared = StoreKitController()

    enum PurchaseResult: Equatable, Sendable {
        case success(productID: String)
        case userCancelled
        case pending
        case failed(String)
    }

    /// All four products keyed by product ID once fetched. Empty until the
    /// first `loadProducts()` completes.
    private(set) var products: [String: Product] = [:]

    /// IDs of all products the user currently holds an active subscription
    /// to (includes free trials). Recomputed every time `Transaction.updates`
    /// fires or on explicit `refreshEntitlements()`.
    private(set) var purchasedProductIDs: Set<String> = []

    /// True after the first products + entitlements load round-trip so the
    /// paywall can show a skeleton vs prices.
    private(set) var isLoaded = false

    private(set) var lastError: String?

    private var updatesTask: Task<Void, Never>?

    private init() {
        // Start listening for StoreKit transaction updates immediately so a
        // purchase made on another device (Family Sharing, restore) reaches
        // us as soon as we launch. The singleton lives for the app's lifetime
        // so the task does not need explicit cancellation in a deinit.
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(transactionResult: update)
            }
        }
    }

    // MARK: - Product loading

    /// Fetch all 4 subscription products from the App Store. Safe to call
    /// repeatedly — `Product.products(for:)` is cached by StoreKit per process.
    func loadProducts() async {
        do {
            let fetched = try await Product.products(for: EntitlementsStore.productIDs)
            self.products = Dictionary(uniqueKeysWithValues: fetched.map { ($0.id, $0) })
            await refreshEntitlements()
            self.isLoaded = true
            self.lastError = nil
        } catch {
            self.lastError = "Couldn't load subscription options: \(error.localizedDescription)"
        }
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async -> PurchaseResult {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed("Receipt could not be verified")
                }
                purchasedProductIDs.insert(transaction.productID)
                await transaction.finish()
                await refreshEntitlements()
                return .success(productID: transaction.productID)
            case .userCancelled:
                return .userCancelled
            case .pending:
                // Pending = parental approval / Ask-to-Buy / SCA. Entitlement
                // will arrive later via Transaction.updates.
                return .pending
            @unknown default:
                return .failed("Unknown purchase result")
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    /// Convenience: purchase by product ID (used from PaywallView).
    func purchase(productID: String) async -> PurchaseResult {
        guard let product = products[productID] else {
            return .failed("Product not available")
        }
        return await purchase(product)
    }

    // MARK: - Restore

    /// Surface Apple's `AppStore.sync()` so the user can manually restore a
    /// purchase made on another device or under a different Apple ID. Apple
    /// requires every subscription app to expose this.
    func restore() async -> Bool {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            return true
        } catch {
            self.lastError = "Restore failed: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Manage subscriptions

    /// Opens the system "Manage Subscription" sheet — the only place users can
    /// cancel / change billing per App Store policy.
    func manageSubscriptions() async {
        // `showManageSubscriptions(in:)` requires a UIWindowScene; reach the
        // foreground scene on the main actor.
        guard let scene = await foregroundScene() else { return }
        do {
            try await AppStore.showManageSubscriptions(in: scene)
        } catch {
            self.lastError = "Couldn't open Manage Subscriptions: \(error.localizedDescription)"
        }
    }

    private func foregroundScene() async -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
    }

    // MARK: - Entitlements scan

    /// Replay `Transaction.currentEntitlements` to recompute `purchasedProductIDs`.
    /// Called on launch, after every purchase, and after every transaction
    /// update from `Transaction.updates`.
    func refreshEntitlements() async {
        var ids: Set<String> = []
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            // Skip expired / revoked.
            if let expiry = transaction.expirationDate, expiry < Date() { continue }
            if transaction.revocationDate != nil { continue }
            ids.insert(transaction.productID)
        }
        self.purchasedProductIDs = ids
    }

    // MARK: - Trial eligibility

    /// True if the user has never used the introductory offer for the given
    /// subscription group. Used to show "7 days free, then $X" vs "Subscribe for $X".
    func isFreeTrialEligible(for product: Product) async -> Bool {
        guard let subscription = product.subscription else { return false }
        return await subscription.isEligibleForIntroOffer
    }

    // MARK: - Transaction listener

    private func handle(transactionResult: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = transactionResult else { return }
        purchasedProductIDs.insert(transaction.productID)
        await transaction.finish()
        await refreshEntitlements()
    }
}
