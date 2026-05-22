import SwiftUI

/// Read-only diagnostics page. Surfaces enough to debug Apple Mail-style
/// "why didn't my message sync" questions without needing logs.
struct DiagnosticsView: View {
    @State private var storeKit = StoreKitController.shared
    @State private var entitlements = EntitlementsStore.shared
    @State private var trackerList = TrackerDomainList.bundled

    var body: some View {
        Form {
            Section("App") {
                row("Version", value: "\(appVersion) (\(buildNumber))")
                row("Min iOS", value: "17.0")
                row("Tier", value: tierLabel)
            }

            Section("Engine") {
                row("Tracker list version", value: trackerList.version)
                row("Tracker host count", value: "\(trackerList.count)")
                row("AI summary backend", value: aiBackendLabel)
                row("Storage backend", value: "SwiftData + App Group .eml")
            }

            Section("Subscriptions") {
                row("Products loaded", value: "\(storeKit.products.count) / 4")
                row("Active entitlements", value: storeKit.purchasedProductIDs.isEmpty
                                                  ? "none"
                                                  : storeKit.purchasedProductIDs.sorted().joined(separator: "\n"))
                if let err = storeKit.lastError {
                    row("Last error", value: err)
                        .foregroundStyle(.red)
                }
            }

            Section("Background tasks") {
                row("Sync ID", value: "com.atrium.brevity.sync")
                row("Snooze ID", value: "com.atrium.brevity.snooze")
                row("Send Later ID", value: "com.atrium.brevity.sendlater")
            }

            Section("Privacy posture") {
                Label("All processing on-device", systemImage: "lock.shield.fill")
                    .foregroundStyle(.green)
                Label("Zero third-party SDKs", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                Label("Data Not Collected", systemImage: "eye.slash.fill")
                    .foregroundStyle(.green)
            }
        }
        .navigationTitle("Diagnostics")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }
    private var buildNumber: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
    }
    private var tierLabel: String {
        switch entitlements.tier {
        case .free: "Free"
        case .pro: "Pro"
        case .proPlus: "Pro+"
        }
    }
    private var aiBackendLabel: String {
        if #available(iOS 26.0, *) {
            return "Foundation Models (on-device, iOS 26+)"
        } else {
            return "NaturalLanguage extractive (on-device, iOS 17+)"
        }
    }

    private func row(_ label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
