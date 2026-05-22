import SwiftUI

struct AddAccountView: View {
    let onAdd: (DemoAccount) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selection: ProviderChoice?

    var body: some View {
        NavigationStack {
            List {
                Section("Pick a provider") {
                    providerRow("Gmail", icon: "envelope.fill", color: .red, choice: .gmail)
                    providerRow("iCloud Mail", icon: "icloud.fill", color: .cyan, choice: .icloud)
                    providerRow("Outlook / Office 365", icon: "tray.full.fill", color: .blue, choice: .outlook)
                    providerRow("Yahoo Mail", icon: "envelope.badge", color: .purple, choice: .yahoo)
                    providerRow("Other (IMAP / SMTP)", icon: "server.rack", color: .gray, choice: .imap)
                }

                Section {
                    EmptyView()
                } footer: {
                    Text("Gmail and Outlook use OAuth — Brevity never sees your password. iCloud and other IMAP servers use an app-specific password stored in Keychain.")
                }
            }
            .navigationTitle("Add Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(item: $selection) { choice in
                ProviderDetailView(choice: choice) { account in
                    onAdd(account)
                    selection = nil
                }
            }
        }
    }

    private func providerRow(_ title: String, icon: String, color: Color, choice: ProviderChoice) -> some View {
        Button {
            selection = choice
        } label: {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(color, in: RoundedRectangle(cornerRadius: 8))
                Text(title).foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary).font(.caption)
            }
        }
    }
}

enum ProviderChoice: String, Identifiable {
    case gmail, icloud, outlook, yahoo, imap
    var id: String { rawValue }
}

struct ProviderDetailView: View {
    let choice: ProviderChoice
    let onComplete: (DemoAccount) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var displayName: String = ""
    @State private var email: String = ""
    @State private var password: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    TextField("Display name", text: $displayName)
                    TextField("Email address", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if choice == .icloud || choice == .imap || choice == .yahoo {
                        SecureField("App password", text: $password)
                    }
                }

                if choice == .imap {
                    Section("Server") {
                        TextField("IMAP host", text: .constant("imap.example.com"))
                            .disabled(true)
                            .foregroundStyle(.secondary)
                        TextField("SMTP host", text: .constant("smtp.example.com"))
                            .disabled(true)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        let account = DemoAccount(
                            displayName: displayName.isEmpty ? choice.rawValue.capitalized : displayName,
                            email: email,
                            provider: choice.rawValue.capitalized,
                            color: colorFor(choice)
                        )
                        onComplete(account)
                    } label: {
                        HStack {
                            Spacer()
                            Text(choice == .gmail || choice == .outlook ? "Continue with OAuth" : "Add Account")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                    .padding(.vertical, 4)
                    .disabled(email.isEmpty)
                } footer: {
                    if choice == .gmail {
                        Text("Gmail opens an Apple-provided web view for sign-in. Tokens are stored in Keychain — Brevity never sees your password.")
                    } else if choice == .outlook {
                        Text("Outlook opens an Apple-provided web view for Microsoft sign-in.")
                    } else {
                        Text("App-specific passwords are stored in Keychain on this device only. Nothing is uploaded.")
                    }
                }
            }
            .navigationTitle(choice.rawValue.capitalized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func colorFor(_ choice: ProviderChoice) -> Color {
        switch choice {
        case .gmail: .red
        case .icloud: .cyan
        case .outlook: .blue
        case .yahoo: .purple
        case .imap: .gray
        }
    }
}
