import SwiftUI

struct TrackingBannerView: View {
    let count: Int

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.body)
                .foregroundStyle(.purple)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(count) \(count == 1 ? "tracker" : "trackers") blocked")
                    .font(.callout.weight(.medium))
                Text("This message tried to load remote tracking pixels. Brevity stripped them.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.purple.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ICSBannerView: View {
    @State private var added = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.plus")
                .font(.body)
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Calendar invite")
                    .font(.callout.weight(.medium))
                Text("Tap Add to put this on your calendar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(added ? "Added" : "Add") {
                // Phase 4: EventKit add — for now toggle local state.
                added = true
            }
            .buttonStyle(.bordered)
            .disabled(added)
        }
        .padding(12)
        .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }
}
