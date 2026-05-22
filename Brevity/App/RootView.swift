import SwiftUI
import WidgetKit

struct RootView: View {
    @Environment(AppRouter.self) private var router
    @State private var store = DemoMessageStore.shared

    var body: some View {
        Group {
            if router.hasOnboarded || ReviewMode.shared.isActive {
                tabs
            } else {
                OnboardingView()
            }
        }
        .overlay(alignment: .top) {
            if ReviewMode.shared.isActive {
                ReviewModeBanner()
                    .padding(.top, 4)
            }
        }
        .onAppear {
            // Push current unread state to the widget so the home-screen widget
            // shows a real number on first install.
            publishUnreadSnapshot()
        }
        .onChange(of: store.unreadCount) { _, _ in
            publishUnreadSnapshot()
        }
    }

    private var tabs: some View {
        @Bindable var router = router
        return TabView(selection: $router.selectedTab) {
            InboxView()
                .tabItem { Label(AppRouter.Tab.inbox.label, systemImage: AppRouter.Tab.inbox.icon) }
                .tag(AppRouter.Tab.inbox)

            SearchView()
                .tabItem { Label(AppRouter.Tab.search.label, systemImage: AppRouter.Tab.search.icon) }
                .tag(AppRouter.Tab.search)

            SettingsView()
                .tabItem { Label(AppRouter.Tab.settings.label, systemImage: AppRouter.Tab.settings.icon) }
                .tag(AppRouter.Tab.settings)
        }
    }

    private func publishUnreadSnapshot() {
        let unread = store.unreadCount
        let latest = store.messages.filter { !$0.isRead }.max(by: { $0.date < $1.date })
        SharedUnreadStore.write(
            unreadCount: unread,
            topSender: latest?.from.name ?? latest?.from.address,
            topSubject: latest?.subject
        )
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}

private struct ReviewModeBanner: View {
    var body: some View {
        Text(ReviewMode.shared.bannerText)
            .font(.caption.weight(.semibold))
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(.yellow.opacity(0.9), in: Capsule())
    }
}

#Preview {
    RootView()
        .environment(AppRouter())
}
