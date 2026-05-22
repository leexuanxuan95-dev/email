import SwiftUI
import StoreKit

/// App-Review-ready subscription paywall. Five placement contexts route here
/// (Settings, locked feature, account limit), but layout + StoreKit wiring
/// are shared. Rules per BRIEF §6 and CONCEPT §11 anti-pattern list:
/// • 44 × 44 pt close X visible at t = 0 in the top-leading toolbar slot.
/// • Annual plan pre-selected (it's the better value); monthly accessible.
/// • Restore Purchases always visible at the bottom.
/// • Plain-English trial copy: "7 days free, then $X / year". No artificial
///   urgency. No countdown timer. No confetti.
struct PaywallView: View {
    let context: PaywallContext

    @Environment(\.dismiss) private var dismiss
    @State private var entitlements = EntitlementsStore.shared
    @State private var storeKit = StoreKitController.shared
    @State private var selectedTier: EntitlementsStore.Tier = .pro
    @State private var annual: Bool = true
    @State private var purchasing = false
    @State private var restoring = false
    @State private var errorMessage: String?
    @State private var successDismissTimer: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header

                    benefits

                    tierToggle
                    plans

                    cta

                    bottomLinks
                }
                .padding(.top, 8)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.tertiary)
                            .frame(width: 44, height: 44, alignment: .leading)
                    }
                    .accessibilityLabel("Close")
                }
            }
            .alert("Couldn't complete purchase",
                   isPresented: Binding(get: { errorMessage != nil },
                                        set: { if !$0 { errorMessage = nil } })) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear {
                if context.requiredTier == .proPlus {
                    selectedTier = .proPlus
                }
                Task {
                    if !storeKit.isLoaded {
                        await storeKit.loadProducts()
                    }
                }
            }
            .onDisappear {
                successDismissTimer?.cancel()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Color.accentColor)
                .symbolRenderingMode(.hierarchical)
            Text(context.headline)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Text(subhead)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }

    // MARK: - Benefits

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            BenefitRow(icon: "sparkles", title: "On-device AI summary & reply")
            BenefitRow(icon: "clock", title: "Snooze and Send Later")
            BenefitRow(icon: "shield.lefthalf.filled", title: "Tracker pixels blocked")
            BenefitRow(icon: "magnifyingglass", title: "Cross-account search")
            BenefitRow(icon: "tray.2", title: "Up to 3 accounts on Pro, unlimited on Pro+")
            if selectedTier == .proPlus {
                BenefitRow(icon: "applewatch", title: "Apple Watch quick reply (Pro+)")
                BenefitRow(icon: "wand.and.rays", title: "Local mail rules (Pro+)")
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Tier toggle

    private var tierToggle: some View {
        Picker("Tier", selection: $selectedTier) {
            Text("Pro").tag(EntitlementsStore.Tier.pro)
            Text("Pro+").tag(EntitlementsStore.Tier.proPlus)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
    }

    // MARK: - Plans

    private var plans: some View {
        VStack(spacing: 10) {
            PlanCard(
                title: planTitle(annual: true),
                product: product(forAnnual: true),
                trialText: trialText(annual: true),
                savings: "Save 50% vs monthly",
                selected: annual
            ) { annual = true }

            PlanCard(
                title: planTitle(annual: false),
                product: product(forAnnual: false),
                trialText: trialText(annual: false),
                savings: nil,
                selected: !annual
            ) { annual = false }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - CTA

    private var cta: some View {
        VStack(spacing: 4) {
            Button {
                Task { await runPurchase() }
            } label: {
                ZStack {
                    if purchasing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(ctaText)
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 16)
            .disabled(purchasing || selectedProduct == nil)

            if !storeKit.isLoaded {
                Text("Loading prices…")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: - Bottom links

    private var bottomLinks: some View {
        VStack(spacing: 8) {
            Button {
                Task { await runRestore() }
            } label: {
                if restoring {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Restoring…")
                    }
                } else {
                    Text("Restore Purchases")
                }
            }
            .font(.callout)
            .disabled(restoring)

            HStack(spacing: 16) {
                Link("Terms", destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/eula.html")!)
                Link("Privacy", destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/privacy.html")!)
                Link("Support", destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/support.html")!)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Subhead copy

    private var subhead: String {
        switch context {
        case .settings:
            return "Three-sentence summaries, Snooze, Send Later, tracker shield, AI replies. Free for 7 days."
        case .accountLimit:
            return "The free tier includes one mail account. Pro adds up to three, Pro+ removes the limit."
        case .lockedFeature(let cap):
            return Self.featureSubhead(cap)
        }
    }

    private static func featureSubhead(_ cap: EntitlementsStore.Capability) -> String {
        switch cap {
        case .aiSummary: return "On-device language model summarizes long emails in three sentences. Nothing leaves your phone."
        case .aiReply: return "Pick a tone — short, standard, or detailed — and Brevity drafts three reply suggestions."
        case .snooze: return "Push the email out of the inbox until tomorrow morning, tonight, or any time you pick."
        case .sendLater: return "Compose now, schedule the actual send for the right moment."
        case .trackingShield: return "Block 200+ known tracker hosts and 1×1 pixels before the message renders."
        case .templates: return "Save replies, intros, and follow-ups, then insert with a shortcut."
        case .smartGestures: return "Customize what swipe-left and swipe-right do — short and long swipes each."
        case .crossAccountSearch: return "Search every account at once instead of one inbox at a time."
        case .multipleAccounts: return "Add Gmail, iCloud, Outlook, and any IMAP account in one unified inbox."
        case .watchApp: return "Triage from your wrist. Reply with templates or dictation."
        case .mailRules: return "If sender is X, do Y. Local-only rules — never written back to your provider."
        case .liveActivity: return "Watch the Send Later queue live on the Lock Screen."
        case .attachmentOCR: return "Search text inside scanned PDF and image attachments."
        case .rsvpEventKit: return "Tap once to add a meeting invite to your Calendar."
        case .cloudKitFamilySync: return "Templates and rules sync across your devices via iCloud."
        case .phishingFlag: return "Flag emails that ask for verification codes or reset links from unknown senders."
        }
    }

    // MARK: - Product lookup

    private func planTitle(annual: Bool) -> String {
        let tierName = selectedTier == .pro ? "Pro" : "Pro+"
        let cadence = annual ? "Annual" : "Monthly"
        return "\(tierName) — \(cadence)"
    }

    private func productID(annual: Bool) -> String {
        switch (selectedTier, annual) {
        case (.pro, true):     return "com.atrium.brevity.pro.annual"
        case (.pro, false):    return "com.atrium.brevity.pro.monthly"
        case (.proPlus, true): return "com.atrium.brevity.proplus.annual"
        case (.proPlus, false): return "com.atrium.brevity.proplus.monthly"
        case (.free, _):       return ""
        }
    }

    private func product(forAnnual annual: Bool) -> Product? {
        storeKit.products[productID(annual: annual)]
    }

    private var selectedProduct: Product? {
        storeKit.products[productID(annual: annual)]
    }

    private func trialText(annual: Bool) -> String {
        let days = selectedTier == .pro ? 7 : 14
        return "\(days) days free, then"
    }

    private var ctaText: String {
        let days = selectedTier == .pro ? 7 : 14
        let tier = selectedTier == .pro ? "Pro" : "Pro+"
        return "Start \(days)-day free trial — \(tier)"
    }

    // MARK: - Actions

    private func runPurchase() async {
        guard let product = selectedProduct else { return }
        purchasing = true
        defer { purchasing = false }
        let result = await storeKit.purchase(product)
        switch result {
        case .success:
            successDismissTimer = Task {
                try? await Task.sleep(for: .milliseconds(500))
                if !Task.isCancelled { dismiss() }
            }
        case .userCancelled:
            break
        case .pending:
            errorMessage = "Purchase is pending approval. You'll get access as soon as it's approved."
        case .failed(let reason):
            errorMessage = reason
        }
    }

    private func runRestore() async {
        restoring = true
        defer { restoring = false }
        let ok = await storeKit.restore()
        if !ok {
            errorMessage = storeKit.lastError ?? "Couldn't restore."
        } else if entitlements.tier > .free {
            dismiss()
        } else {
            errorMessage = "No previous purchases found on this Apple ID."
        }
    }
}

// MARK: - Atoms

private struct BenefitRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
            Text(title).font(.callout)
            Spacer()
        }
    }
}

private struct PlanCard: View {
    let title: String
    let product: Product?
    let trialText: String
    let savings: String?
    let selected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title).font(.headline)
                        if let savings {
                            Text(savings)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.green, in: Capsule())
                        }
                    }
                    if let product {
                        Text("\(trialText) \(product.displayPrice)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Loading…")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selected ? Color.accentColor : Color.secondary.opacity(0.3),
                            lineWidth: selected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PaywallView(context: .settings)
}
