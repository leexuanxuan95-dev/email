import SwiftUI

/// One row in the inbox / search list. Visual hierarchy:
///   - colored avatar circle (sender initial; color from category)
///   - sender name (bold) and timestamp (caption, secondary)
///   - subject (semibold if unread)
///   - body preview (two lines, secondary)
///   - chips row (category, tracker count, ICS invite, star)
struct MessageRowView: View {
    let message: DemoMessage

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            avatar

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(message.from.name ?? message.from.address)
                        .font(.subheadline.weight(message.isRead ? .medium : .semibold))
                        .lineLimit(1)
                    if !message.isRead {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 6, height: 6)
                    }
                    Spacer()
                    Text(relativeDate(message.date))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.tertiary)
                }
                Text(message.subject)
                    .font(.subheadline.weight(message.isRead ? .regular : .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(message.plainBody)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    CategoryChip(category: message.category)
                    if message.trackingPixels > 0 {
                        Label("\(message.trackingPixels)", systemImage: "shield.lefthalf.filled")
                            .labelStyle(.titleAndIcon)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.purple)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.purple.opacity(0.12), in: Capsule())
                    }
                    if message.hasICS == true {
                        Label("Invite", systemImage: "calendar")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6).padding(.vertical, 2)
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
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 6)
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [avatarColor.opacity(0.85), avatarColor],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
            Text(avatarInitial)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 38, height: 38)
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.4), lineWidth: 0.5)
        )
    }

    private var avatarInitial: String {
        let source = message.from.name ?? message.from.address
        return source.first.map { String($0).uppercased() } ?? "?"
    }

    private var avatarColor: Color {
        switch message.category {
        case .communication: .blue
        case .notification: .indigo
        case .promotion: .pink
        case .receipt: .green
        case .travel: .orange
        case .social: .teal
        case .other: Color(.systemGray)
        }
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
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.14), in: Capsule())
    }

    private var color: Color {
        switch category {
        case .communication: .blue
        case .notification: .indigo
        case .promotion: .pink
        case .receipt: .green
        case .travel: .orange
        case .social: .teal
        case .other: Color.gray
        }
    }
}
