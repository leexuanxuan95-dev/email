import WidgetKit
import SwiftUI

struct UnreadCountWidget: Widget {
    let kind: String = "com.atrium.brevity.UnreadCountWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            UnreadCountWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Unread Count")
        .description("Shows the number of unread emails across all of your accounts.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), unreadCount: 3, topSender: "Sarah Chen", topSubject: "Re: Q3 launch plan")
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(snapshotFromStore())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = snapshotFromStore()
        // Refresh every 15 minutes — matches BGAppRefresh cadence in the main app.
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func snapshotFromStore() -> Entry {
        let s = SharedUnreadStore.read()
        return Entry(
            date: Date(),
            unreadCount: s.unreadCount,
            topSender: s.topSender,
            topSubject: s.topSubject
        )
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let unreadCount: Int
    let topSender: String?
    let topSubject: String?
}

struct UnreadCountWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "tray.full.fill")
                Text("Brevity")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.tint)
            Spacer()
            Text("\(entry.unreadCount)")
                .font(.system(size: 50, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
            Text(entry.unreadCount == 1 ? "unread" : "unread")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "tray.full.fill")
                Text("Brevity")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(entry.unreadCount) unread")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.tint)

            Divider()

            if let sender = entry.topSender, let subject = entry.topSubject, entry.unreadCount > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Latest")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(sender)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(subject)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            } else {
                Text("Inbox zero")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text("\(entry.unreadCount)")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("inbox")
                    .font(.system(size: 9, weight: .semibold))
                    .textCase(.uppercase)
            }
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "tray.full.fill")
                Text("Brevity")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(entry.unreadCount)")
                    .font(.caption.weight(.bold))
            }
            if let sender = entry.topSender {
                Text(sender)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
            }
            if let subject = entry.topSubject {
                Text(subject)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    private var inline: some View {
        Text("Brevity · \(entry.unreadCount) unread")
    }
}

#Preview(as: .systemSmall) {
    UnreadCountWidget()
} timeline: {
    Entry(date: Date(), unreadCount: 7, topSender: "Sarah Chen", topSubject: "Re: Q3 launch plan")
    Entry(date: Date(), unreadCount: 0, topSender: nil, topSubject: nil)
}
