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
                // Sender + subject header
                VStack(alignment: .leading, spacing: 4) {
                    Text(message.subject)
                        .font(.title2.weight(.semibold))
                    HStack(spacing: 6) {
                        Text(message.from.name ?? message.from.address)
                            .font(.subheadline.weight(.semibold))
                        Text(message.date, style: .date)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 6) {
                        Text("To: \(message.to.map { $0.address }.joined(separator: ", "))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // AI summary card (Pro)
                AISummaryCard(
                    summary: summary,
                    loading: summaryLoading,
                    available: entitlements.has(.aiSummary),
                    onSummarize: { Task { await runSummary() } },
                    onUpsell: { paywallContext = .lockedFeature(.aiSummary) }
                )
                .padding(.horizontal, 16)

                // Tracking pixel banner
                if message.trackingPixels > 0 {
                    TrackingBannerView(count: message.trackingPixels)
                        .padding(.horizontal, 16)
                }

                // ICS invite banner
                if message.hasICS == true {
                    ICSBannerView()
                        .padding(.horizontal, 16)
                }

                // Body
                Text(message.plainBody)
                    .font(.body)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                    .textSelection(.enabled)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                    if entitlements.has(.aiReply) {
                        replyOpen = true
                    } else {
                        paywallContext = .lockedFeature(.aiReply)
                    }
                } label: {
                    Label("Reply", systemImage: "arrowshape.turn.up.left")
                }
                Spacer()
                Button {
                    if entitlements.has(.snooze) {
                        snoozeOpen = true
                    } else {
                        paywallContext = .lockedFeature(.snooze)
                    }
                } label: {
                    Label("Snooze", systemImage: "clock")
                }
                Spacer()
                Button {
                    DemoMessageStore.shared.archive(message.id)
                } label: {
                    Label("Archive", systemImage: "archivebox")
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
