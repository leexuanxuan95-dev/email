import SwiftUI

struct TemplatesView: View {
    @State private var entitlements = EntitlementsStore.shared
    @State private var templates: [Template] = Template.starterPack
    @State private var paywallOpen = false

    var body: some View {
        List {
            if !entitlements.has(.templates) {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Templates are a Pro feature").font(.headline)
                            Text("Save canned replies, intros, and follow-ups, then insert with a shortcut.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Unlock") { paywallOpen = true }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                    }
                }
            }

            Section("Starter pack") {
                ForEach(templates) { t in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(t.name).font(.headline)
                            Spacer()
                            if let shortcut = t.shortcut {
                                Text(shortcut)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(Color.secondary.opacity(0.15), in: Capsule())
                            }
                        }
                        Text(t.body)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle("Templates")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $paywallOpen) {
            PaywallView(context: .lockedFeature(.templates))
        }
    }
}

struct Template: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var body: String
    var shortcut: String?

    static let starterPack: [Template] = [
        Template(name: "Quick yes",
                 body: "Sounds good — let's do it. I'll send a calendar invite shortly.",
                 shortcut: "/yes"),
        Template(name: "Polite no",
                 body: "Thanks for thinking of me. I won't be able to take this on right now, but please keep me in the loop for the next round.",
                 shortcut: "/no"),
        Template(name: "Follow up",
                 body: "Just bumping this up — happy to chat when you have a minute.",
                 shortcut: "/follow"),
    ]
}
