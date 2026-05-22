import SwiftUI

struct AccountListView: View {
    @State private var entitlements = EntitlementsStore.shared
    @State private var accounts: [DemoAccount] = DemoAccount.demoAccounts()
    @State private var addAccountOpen = false
    @State private var paywallOpen = false

    var body: some View {
        List {
            Section {
                ForEach(accounts) { acct in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(acct.color)
                            .frame(width: 32, height: 32)
                            .overlay {
                                Text(String((acct.email.first ?? "?").uppercased()))
                                    .font(.headline)
                                    .foregroundStyle(.white)
                            }
                        VStack(alignment: .leading) {
                            Text(acct.displayName).font(.subheadline.weight(.semibold))
                            Text(acct.email).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(acct.provider.uppercased())
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.15), in: Capsule())
                    }
                }
                .onDelete { idx in accounts.remove(atOffsets: idx) }
            } header: {
                HStack {
                    Text("Connected (\(accounts.count) of \(entitlements.accountLimit == 99 ? "Unlimited" : "\(entitlements.accountLimit)"))")
                    Spacer()
                }
            }

            Section {
                Button {
                    if accounts.count >= entitlements.accountLimit {
                        paywallOpen = true
                    } else {
                        addAccountOpen = true
                    }
                } label: {
                    Label("Add Account", systemImage: "plus.circle")
                }
            }
        }
        .navigationTitle("Mail accounts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $addAccountOpen) {
            AddAccountView { newAccount in
                accounts.append(newAccount)
                addAccountOpen = false
            }
        }
        .sheet(isPresented: $paywallOpen) {
            PaywallView(context: .lockedFeature(.multipleAccounts))
        }
    }
}

struct DemoAccount: Identifiable, Equatable {
    let id = UUID()
    var displayName: String
    var email: String
    var provider: String
    var color: Color

    static func demoAccounts() -> [DemoAccount] {
        [
            DemoAccount(displayName: "Personal", email: "demo@brevitydemo.com", provider: "Gmail", color: .blue)
        ]
    }
}
