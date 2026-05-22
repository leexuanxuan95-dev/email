import SwiftUI

struct MessageRowView: View {
    let message: DemoMessage

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Unread dot
            Circle()
                .fill(message.isRead ? Color.clear : Color.accentColor)
                .frame(width: 8, height: 8)
                .padding(.top, 8)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(message.from.name ?? message.from.address)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer()
                    Text(relativeDate(message.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(message.subject)
                    .font(.subheadline)
                    .fontWeight(message.isRead ? .regular : .semibold)
                    .lineLimit(1)
                Text(message.plainBody)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    CategoryChip(category: message.category)
                    if message.trackingPixels > 0 {
                        Label("\(message.trackingPixels)", systemImage: "shield.lefthalf.filled")
                            .labelStyle(.titleAndIcon)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.purple)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.12), in: Capsule())
                    }
                    if message.hasICS == true {
                        Label("Invite", systemImage: "calendar")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.12), in: Capsule())
                    }
                    Spacer()
                    if message.isStarred {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
                .labelStyle(.titleAndIcon)
            }
        }
        .padding(.vertical, 6)
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct CategoryChip: View {
    let category: MailCategory

    var body: some View {
        Text(category.displayName)
            .font(.caption2.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.12), in: Capsule())
    }

    private var color: Color {
        switch category {
        case .communication: .blue
        case .notification: .indigo
        case .promotion: .pink
        case .receipt: .green
        case .travel: .orange
        case .social: .teal
        case .other: .secondary
        }
    }
}
