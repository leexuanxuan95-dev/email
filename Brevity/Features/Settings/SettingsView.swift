import SwiftUI

struct SettingsView: View {
    @Environment(AppRouter.self) private var router
    @State private var entitlements = EntitlementsStore.shared
    @State private var paywallOpen = false

    var body: some View {
        NavigationStack {
            List {
                // Subscription / Pro upsell row
                Section {
                    Button {
                        paywallOpen = true
                    } label: {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading) {
                                Text(entitlements.tier == .free ? "Brevity Pro" : "Subscription")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(subscriptionDetail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Section("Accounts") {
                    NavigationLink {
                        AccountListView()
                    } label: {
                        Label("Mail accounts", systemImage: "person.crop.circle")
                    }
                }

                Section("Reading") {
                    NavigationLink {
                        TrackingShieldSettingsView()
                    } label: {
                        Label("Tracker shield", systemImage: "shield.lefthalf.filled")
                    }
                    NavigationLink {
                        GestureSettingsView()
                    } label: {
                        Label("Swipe gestures", systemImage: "hand.draw")
                    }
                    NavigationLink {
                        AppearanceSettingsView()
                    } label: {
                        Label("Appearance", systemImage: "paintbrush")
                    }
                }

                Section("Writing") {
                    NavigationLink {
                        TemplatesView()
                    } label: {
                        Label("Templates", systemImage: "doc.text")
                    }
                }

                Section("Automation") {
                    NavigationLink {
                        MailRulesView()
                    } label: {
                        Label("Mail rules", systemImage: "wand.and.rays")
                    }
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0 (1)")
                            .foregroundStyle(.secondary)
                    }
                    Link(destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/privacy.html")!) {
                        Label("Privacy policy", systemImage: "lock")
                    }
                    Link(destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/eula.html")!) {
                        Label("Terms of use", systemImage: "doc.text.fill")
                    }
                    Link(destination: URL(string: "https://leexuanxuan95-dev.github.io/brevity/support.html")!) {
                        Label("Support", systemImage: "questionmark.circle")
                    }
                    NavigationLink {
                        DiagnosticsView()
                    } label: {
                        Label("Diagnostics", systemImage: "stethoscope")
                    }
                }

                #if DEBUG
                Section("Debug · tier preview") {
                    Picker("Tier", selection: Binding(
                        get: { entitlements.tier },
                        set: { entitlements.setTierForPreview($0) })
                    ) {
                        Text("Free").tag(EntitlementsStore.Tier.free)
                        Text("Pro").tag(EntitlementsStore.Tier.pro)
                        Text("Pro+").tag(EntitlementsStore.Tier.proPlus)
                    }
                    .pickerStyle(.segmented)
                }
                #endif
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $paywallOpen) {
                PaywallView(context: .settings)
            }
            .onAppear {
                if router.screenshotForcesPaywall {
                    router.screenshotForcesPaywall = false
                    paywallOpen = true
                }
            }
        }
    }

    private var subscriptionDetail: String {
        switch entitlements.tier {
        case .free: "Unlock AI summary, Snooze, Send Later, and more"
        case .pro: "Pro — thanks for supporting Brevity"
        case .proPlus: "Pro+ — thanks for supporting Brevity"
        }
    }
}
