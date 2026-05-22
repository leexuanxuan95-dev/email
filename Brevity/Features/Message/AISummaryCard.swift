import SwiftUI

struct AISummaryCard: View {
    let summary: String?
    let loading: Bool
    let available: Bool
    let onSummarize: () -> Void
    let onUpsell: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .foregroundStyle(Color.accentColor)
                Text("Brevity Summary")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if !available {
                    Text("Pro")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.accentColor, in: Capsule())
                }
            }

            if let summary {
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(.primary)
            } else if loading {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Reading your email…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if available {
                Button(action: onSummarize) {
                    Label("Summarize in 3 sentences", systemImage: "wand.and.stars")
                        .font(.callout.weight(.medium))
                }
                .buttonStyle(.bordered)
            } else {
                Button(action: onUpsell) {
                    Label("Upgrade for AI summary", systemImage: "sparkles")
                        .font(.callout.weight(.medium))
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(14)
        .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
    }
}
