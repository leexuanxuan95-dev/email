import SwiftUI

/// First-launch welcome. Three highlights (multi-account, on-device AI,
/// tracker shield) → "Get Started" CTA that routes to the inbox. No paywall on
/// first launch (BRIEF §6 / CONCEPT §11) — paywall appears only when the user
/// taps a Pro-locked feature.
struct OnboardingView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 32) {
            Spacer().frame(height: 32)

            VStack(spacing: 12) {
                Image(systemName: "tray.full.fill")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(Color.accentColor)
                    .symbolRenderingMode(.hierarchical)
                Text("Brevity")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                Text("Three-sentence email.\nAll your accounts.\nNothing in the cloud.")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)
            }

            VStack(alignment: .leading, spacing: 24) {
                Feature(
                    icon: "tray.2",
                    title: "Unified inbox",
                    detail: "Gmail, iCloud, Outlook, and any IMAP — one timeline, real push, every flag synced."
                )
                Feature(
                    icon: "sparkles",
                    title: "On-device summary",
                    detail: "Long emails collapse to three sentences. Apple's on-device language model — nothing leaves your phone."
                )
                Feature(
                    icon: "shield.lefthalf.filled",
                    title: "Tracker pixels blocked",
                    detail: "200+ tracker hosts and 1×1 pixels stripped before the message renders. Counter shown so you know."
                )
            }
            .padding(.horizontal, 32)

            Spacer()

            VStack(spacing: 8) {
                Button {
                    router.go(.inbox)
                } label: {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 24)

                Text("No account required. Cancel anytime.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.bottom, 16)
            }
        }
    }
}

private struct Feature: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    OnboardingView()
        .environment(AppRouter())
}
