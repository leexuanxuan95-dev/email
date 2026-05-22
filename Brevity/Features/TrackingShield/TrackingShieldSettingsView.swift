import SwiftUI

struct TrackingShieldSettingsView: View {
    @AppStorage("brevity.tracking.policy") private var policy: String = "block"
    @AppStorage("brevity.tracking.showCounter") private var showCounter: Bool = true

    var body: some View {
        Form {
            Section {
                Picker("When messages load images", selection: $policy) {
                    Text("Block trackers").tag("block")
                    Text("Ask each message").tag("ask")
                    Text("Allow all").tag("allow")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Policy")
            } footer: {
                Text("Brevity ships a list of \(TrackerDomainList.bundled.count)+ tracker hosts and detects 1×1 pixels. Updates ship via App Store updates only — no telemetry leaves your phone.")
            }

            Section {
                Toggle("Show counter on each message", isOn: $showCounter)
            } footer: {
                Text("Each message shows a small badge with how many trackers were blocked.")
            }

            Section("How it works") {
                LabeledRow(icon: "1.circle", title: "Pre-parser pass", text: "Tracker hosts in the message body are replaced with a transparent placeholder before rendering.")
                LabeledRow(icon: "2.circle", title: "WebKit rule list", text: "Anything the pre-parser missed (CSS backgrounds, picture srcset) is blocked at render time.")
                LabeledRow(icon: "3.circle", title: "1×1 pixel heuristic", text: "Any image with 1×1 dimensions is stripped, even from unlisted hosts.")
            }
        }
        .navigationTitle("Tracker shield")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LabeledRow: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundStyle(.purple).font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
