import SwiftUI

struct MessageView: View {
    let message: DemoMessage
    @State private var entitlements = EntitlementsStore.shared
    @State private var summary: String? = nil
    @State private var summaryLoading = false
    @State private var snoozeOpen = false
    @State private var replyOpen = false
    @State private var paywallContext: PaywallContext?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                senderHeader

                AISummaryCard(
                    summary: summary,
                    loading: summaryLoading,
                    available: entitlements.has(.aiSummary),
                    onSummarize: { Task { await runSummary() } },
                    onUpsell: { paywallContext = .lockedFeature(.aiSummary) }
                )
                .padding(.horizontal, 16)

                if message.trackingPixels > 0 {
                    TrackingBannerView(count: message.trackingPixels)
                        .padding(.horizontal, 16)
                }

                if message.hasICS == true {
                    ICSBannerView()
                        .padding(.horizontal, 16)
                }

                if PhishingDetector.likelyPhishing(subject: message.subject,
                                                  body: message.plainBody,
                                                  from: message.from.address) {
                    PhishingBannerView()
                        .padding(.horizontal, 16)
                }

                Divider()
                    .padding(.horizontal, 16)

                Text(message.plainBody)
                    .font(.callout)
                    .lineSpacing(4)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                    .textSelection(.enabled)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                ToolbarButton(label: "Reply", systemImage: "arrowshape.turn.up.left") {
                    if entitlements.has(.aiReply) { replyOpen = true }
                    else { paywallContext = .lockedFeature(.aiReply) }
                }
                Spacer()
                ToolbarButton(label: "Snooze", systemImage: "clock") {
                    if entitlements.has(.snooze) { snoozeOpen = true }
                    else { paywallContext = .lockedFeature(.snooze) }
                }
                Spacer()
                ToolbarButton(label: "Archive", systemImage: "archivebox", role: .destructive) {
                    DemoMessageStore.shared.archive(message.id)
                }
            }
        }
        .sheet(isPresented: $snoozeOpen) {
            SnoozeSheet(message: message) { date in
                DemoMessageStore.shared.snooze(message.id, until: date)
                snoozeOpen = false
            }
        }
        .sheet(isPresented: $replyOpen) {
            ComposeView(replyingTo: message)
        }
        .sheet(item: $paywallContext) { ctx in
            PaywallView(context: ctx)
        }
    }

    private var senderHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message.subject)
                .font(.title3.weight(.semibold))
                .lineSpacing(2)
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [.blue, .purple],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                    Text(initial)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(message.from.name ?? message.from.address)
                        .font(.subheadline.weight(.semibold))
                    Text(message.from.address)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(message.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Text("To:")
                    .foregroundStyle(.secondary)
                Text(message.to.map { $0.address }.joined(separator: ", "))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .font(.caption)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var initial: String {
        let source = message.from.name ?? message.from.address
        return source.first.map { String($0).uppercased() } ?? "?"
    }

    private func runSummary() async {
        guard entitlements.has(.aiSummary) else { return }
        summaryLoading = true
        defer { summaryLoading = false }
        do {
            let summarizer = AISummarizerFactory.make()
            let result = try await summarizer.summarize(message.plainBody)
            summary = result
        } catch {
            summary = "Couldn't summarize this message."
        }
    }
}

private struct ToolbarButton: View {
    let label: String
    let systemImage: String
    var role: ButtonRole? = nil
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .font(.body)
                Text(label)
                    .font(.caption2)
            }
        }
    }
}
