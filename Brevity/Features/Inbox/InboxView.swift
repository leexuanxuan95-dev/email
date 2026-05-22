import SwiftUI

struct InboxView: View {
    @Environment(AppRouter.self) private var router
    @State private var store = DemoMessageStore.shared
    @State private var entitlements = EntitlementsStore.shared
    @State private var selectedCategory: MailCategory? = nil
    @State private var snoozeTarget: DemoMessage?
    @State private var composeOpen = false
    @State private var paywallContext: PaywallContext?

    var body: some View {
        NavigationStack {
            List {
                if !filtered.isEmpty {
                    ForEach(filtered) { message in
                        NavigationLink(value: message.id) {
                            MessageRowView(message: message)
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                if entitlements.has(.snooze) {
                                    snoozeTarget = message
                                } else {
                                    paywallContext = .lockedFeature(.snooze)
                                }
                            } label: {
                                Label("Snooze", systemImage: "clock")
                            }
                            .tint(.purple)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                store.archive(message.id)
                            } label: {
                                Label("Archive", systemImage: "archivebox")
                            }
                            Button {
                                store.toggleStarred(message.id)
                            } label: {
                                Label("Star", systemImage: message.isStarred ? "star.slash" : "star")
                            }
                            .tint(.yellow)
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "No messages",
                        systemImage: "tray",
                        description: Text("Add a mail account from Settings or filter another category.")
                    )
                }
            }
            .listStyle(.plain)
            .navigationTitle("Inbox")
            .navigationDestination(for: String.self) { messageID in
                if let message = store.messages.first(where: { $0.id == messageID }) {
                    MessageView(message: message)
                        .onAppear { store.markRead(messageID) }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button { selectedCategory = nil } label: {
                            Label("All", systemImage: selectedCategory == nil ? "checkmark" : "tray")
                        }
                        Divider()
                        ForEach(MailCategory.allCases, id: \.self) { cat in
                            Button {
                                selectedCategory = cat
                            } label: {
                                Label(cat.displayName, systemImage: selectedCategory == cat ? "checkmark" : "tag")
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        composeOpen = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            .sheet(item: $snoozeTarget) { msg in
                SnoozeSheet(message: msg) { date in
                    store.snooze(msg.id, until: date)
                    snoozeTarget = nil
                }
            }
            .sheet(isPresented: $composeOpen) {
                ComposeView(replyingTo: nil)
            }
            .sheet(item: $paywallContext) { ctx in
                PaywallView(context: ctx)
            }
        }
    }

    private var filtered: [DemoMessage] {
        let active = store.messages.filter { $0.snoozedUntil == nil }
        guard let selectedCategory else {
            return active.sorted(by: { $0.date > $1.date })
        }
        return active.filter { $0.category == selectedCategory }
            .sorted(by: { $0.date > $1.date })
    }
}

#Preview {
    InboxView()
        .environment(AppRouter())
}
