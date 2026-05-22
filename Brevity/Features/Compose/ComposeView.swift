import SwiftUI

struct ComposeView: View {
    let replyingTo: DemoMessage?
    @Environment(\.dismiss) private var dismiss
    @State private var entitlements = EntitlementsStore.shared
    @State private var to: String = ""
    @State private var cc: String = ""
    @State private var subject: String = ""
    @State private var messageBody: String = ""
    @State private var aiTone: ReplyTone = .standard
    @State private var aiSuggestions: [String] = []
    @State private var aiLoading = false
    @State private var paywallContext: PaywallContext?
    @State private var sendLaterOpen = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("To", text: $to, axis: .horizontal)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)
                    TextField("Cc", text: $cc, axis: .horizontal)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.emailAddress)
                    TextField("Subject", text: $subject)
                }

                if !aiSuggestions.isEmpty {
                    Section("Suggested replies") {
                        ForEach(aiSuggestions, id: \.self) { suggestion in
                            Button {
                                messageBody = suggestion
                            } label: {
                                Text(suggestion)
                                    .font(.callout)
                                    .multilineTextAlignment(.leading)
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                }

                Section("Message") {
                    TextEditor(text: $messageBody)
                        .frame(minHeight: 200)
                        .textInputAutocapitalization(.sentences)
                }

                if replyingTo != nil {
                    Section {
                        Picker("Tone", selection: $aiTone) {
                            ForEach(ReplyTone.allCases, id: \.self) { tone in
                                Text(tone.label).tag(tone)
                            }
                        }
                        .pickerStyle(.segmented)

                        Button {
                            if entitlements.has(.aiReply) {
                                Task { await suggestReplies() }
                            } else {
                                paywallContext = .lockedFeature(.aiReply)
                            }
                        } label: {
                            HStack {
                                Label("Suggest with AI", systemImage: "wand.and.stars")
                                Spacer()
                                if !entitlements.has(.aiReply) {
                                    Text("Pro")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6).padding(.vertical, 2)
                                        .background(Color.accentColor, in: Capsule())
                                }
                            }
                        }
                        .disabled(aiLoading)
                    }
                }
            }
            .navigationTitle(replyingTo == nil ? "New Message" : "Reply")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Menu {
                        Button("Send Now") {
                            dismiss()
                        }
                        Button {
                            if entitlements.has(.sendLater) {
                                sendLaterOpen = true
                            } else {
                                paywallContext = .lockedFeature(.sendLater)
                            }
                        } label: {
                            Label("Send Later", systemImage: "clock.arrow.circlepath")
                        }
                    } label: {
                        Text("Send")
                            .fontWeight(.semibold)
                    }
                }
            }
            .onAppear(perform: prefillFromReply)
            .sheet(isPresented: $sendLaterOpen) {
                SendLaterSheet { _ in
                    sendLaterOpen = false
                    dismiss()
                }
            }
            .sheet(item: $paywallContext) { ctx in
                PaywallView(context: ctx)
            }
        }
    }

    private func prefillFromReply() {
        guard let replyingTo else { return }
        to = replyingTo.from.address
        subject = replyingTo.subject.hasPrefix("Re:") ? replyingTo.subject : "Re: \(replyingTo.subject)"
        messageBody = "\n\n---\nOn \(formatted(replyingTo.date)), \(replyingTo.from.name ?? replyingTo.from.address) wrote:\n\(replyingTo.plainBody.prefix(500))…"
    }

    private func suggestReplies() async {
        aiLoading = true
        defer { aiLoading = false }
        let summarizer = AISummarizerFactory.make()
        var newSuggestions: [String] = []
        for tone in ReplyTone.allCases {
            if let result = try? await summarizer.reply(to: replyingTo?.plainBody ?? "", tone: tone) {
                newSuggestions.append(result)
            }
        }
        aiSuggestions = newSuggestions
    }

    private func formatted(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().year().hour().minute())
    }
}

private extension ReplyTone {
    var label: String {
        switch self {
        case .short: "Short"
        case .standard: "Standard"
        case .detailed: "Detailed"
        }
    }
}
