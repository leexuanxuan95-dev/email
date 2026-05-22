import SwiftUI

/// Phase-3 scaffold paywall. Layout is App Review-ready:
/// • Close button is a 44×44 pt X visible at t=0 top-right (BRIEF §6 / CONCEPT §11).
/// • Annual plan is preselected; monthly accessible via the segmented control.
/// • Restore Purchases button always visible.
/// • No countdown timer. No artificial urgency.
/// • Free-trial copy clearly states "Free for 7 / 14 days, then $X / month".
///
/// Phase 4 wires the actual StoreKit purchase + restore flow; here the
/// buttons are inert except for the local-only "preview tier" debug switch.
struct PaywallView: View {
    let context: PaywallContext

    @Environment(\.dismiss) private var dismiss
    @State private var entitlements = EntitlementsStore.shared
    @State private var selectedTier: EntitlementsStore.Tier = .pro
    @State private var annual: Bool = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header

                    benefits

                    tierToggle
                    plans

                    Button {
                        // Phase 4: kick off StoreKit purchase. For Phase 3 we
                        // simulate by setting the in-memory tier so the user
                        // can keep exercising the gated surfaces.
                        #if DEBUG
                        entitlements.setTierForPreview(selectedTier)
                        #endif
                        dismiss()
                    } label: {
                        Text(ctaText)
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.horizontal, 16)

                    HStack(spacing: 16) {
                        Button("Restore Purchases") {
                            // Phase 4: StoreKit AppStore.sync()
                        }
                        Link("Terms", destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/eula.html")!)
                        Link("Privacy", destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/privacy.html")!)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 16)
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
            .onAppear {
                if context.requiredTier == .proPlus {
                    selectedTier = .proPlus
                }
            }
        }
    }

    // MARK: - Sections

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

    private var tierToggle: some View {
        Picker("Tier", selection: $selectedTier) {
            Text("Pro").tag(EntitlementsStore.Tier.pro)
            Text("Pro+").tag(EntitlementsStore.Tier.proPlus)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
    }

    private var plans: some View {
        VStack(spacing: 10) {
            PlanCard(
                title: annualLabel,
                price: priceText(annual: true),
                trial: trialText,
                savings: selectedTier == .pro ? "Save 50% vs monthly" : "Save 50% vs monthly",
                selected: annual
            ) {
                annual = true
            }
            PlanCard(
                title: monthlyLabel,
                price: priceText(annual: false),
                trial: trialText,
                savings: nil,
                selected: !annual
            ) {
                annual = false
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Plan labels

    private var annualLabel: String { selectedTier == .pro ? "Pro — Annual" : "Pro+ — Annual" }
    private var monthlyLabel: String { selectedTier == .pro ? "Pro — Monthly" : "Pro+ — Monthly" }

    private func priceText(annual: Bool) -> String {
        switch (selectedTier, annual) {
        case (.pro, true): return "$29.99 / year"
        case (.pro, false): return "$4.99 / month"
        case (.proPlus, true): return "$59.99 / year"
        case (.proPlus, false): return "$9.99 / month"
        case (.free, _): return ""
        }
    }

    private var trialText: String {
        selectedTier == .pro ? "7 days free, then" : "14 days free, then"
    }

    private var ctaText: String {
        let tier = selectedTier == .pro ? "Pro" : "Pro+"
        return "Start \(selectedTier == .pro ? "7-day" : "14-day") free trial — \(tier)"
    }
}

private struct BenefitRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
            Text(title)
                .font(.callout)
            Spacer()
        }
    }
}

private struct PlanCard: View {
    let title: String
    let price: String
    let trial: String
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
                    Text("\(trial) \(price)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: selected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PaywallView(context: .settings)
}
