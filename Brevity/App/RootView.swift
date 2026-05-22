import SwiftUI

struct RootView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch router.root {
                case .onboarding:
                    PlaceholderScreen(
                        title: "Brevity",
                        subtitle: "Three-sentence email.\nAll your accounts.\nNothing in the cloud.",
                        cta: "Get Started"
                    ) {
                        router.go(.inbox)
                    }
                case .inbox:
                    PlaceholderScreen(
                        title: "Inbox",
                        subtitle: "Phase 1 scaffold — engine + UI ship in Phase 2/3.",
                        cta: "Settings"
                    ) {
                        router.go(.settings)
                    }
                case .settings:
                    PlaceholderScreen(
                        title: "Settings",
                        subtitle: "Phase 1 scaffold.",
                        cta: "Back to Inbox"
                    ) {
                        router.go(.inbox)
                    }
                }
            }

            if ReviewMode.shared.isActive {
                ReviewModeBanner(text: ReviewMode.shared.bannerText)
            }
        }
    }
}

private struct PlaceholderScreen: View {
    let title: String
    let subtitle: String
    let cta: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(title)
                .font(.system(size: 48, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Spacer()
            Button(action: action) {
                Text(cta)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
    }
}

private struct ReviewModeBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(.yellow.opacity(0.9), in: Capsule())
            .padding(.top, 8)
    }
}

#Preview {
    RootView()
        .environment(AppRouter())
}
