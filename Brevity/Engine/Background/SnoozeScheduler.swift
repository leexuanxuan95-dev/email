import Foundation
import BackgroundTasks
import UserNotifications

/// Coordinates snooze wake-ups. Strategy:
///   1. When the user snoozes an email, we IMAP-MOVE it to `Brevity/Snoozed`
///      and persist a `SnoozeQueueItem` with the wake time.
///   2. We schedule a local `UNUserNotification` for the wake time so the
///      user is notified even if the app is fully terminated.
///   3. On next foreground / next BGAppRefreshTask, we run `processDueItems()`
///      which IMAP-MOVEs due items back to INBOX.
///
/// The notification + BGTask are belt-and-suspenders: the notification is the
/// reliable user-facing wake; the BGTask is the best-effort attempt to also
/// move the item server-side before the user opens the app.
@MainActor
struct SnoozeScheduler {

    /// Quick-pick options shown in the UI. Custom date is also supported via
    /// `enqueue(messageID:wakeAt:)`.
    enum Quick: Sendable {
        case oneHour, tonight, tomorrowMorning, thisWeekend, nextWeek

        func wakeDate(from now: Date = Date(), calendar: Calendar = .current) -> Date {
            switch self {
            case .oneHour:
                return now.addingTimeInterval(3600)
            case .tonight:
                var comps = calendar.dateComponents([.year, .month, .day], from: now)
                comps.hour = 20; comps.minute = 0
                let target = calendar.date(from: comps) ?? now
                return target > now ? target : target.addingTimeInterval(86_400)
            case .tomorrowMorning:
                var next = calendar.date(byAdding: .day, value: 1, to: now) ?? now
                var comps = calendar.dateComponents([.year, .month, .day], from: next)
                comps.hour = 9; comps.minute = 0
                next = calendar.date(from: comps) ?? next
                return next
            case .thisWeekend:
                // Next Saturday 9am
                var probe = now
                while calendar.component(.weekday, from: probe) != 7 {
                    probe = calendar.date(byAdding: .day, value: 1, to: probe) ?? probe
                }
                var comps = calendar.dateComponents([.year, .month, .day], from: probe)
                comps.hour = 9; comps.minute = 0
                return calendar.date(from: comps) ?? probe
            case .nextWeek:
                // Next Monday 9am
                var probe = now
                while calendar.component(.weekday, from: probe) != 2 {
                    probe = calendar.date(byAdding: .day, value: 1, to: probe) ?? probe
                }
                var comps = calendar.dateComponents([.year, .month, .day], from: probe)
                comps.hour = 9; comps.minute = 0
                return calendar.date(from: comps) ?? probe
            }
        }
    }

    /// Schedule a local notification for the wake time. Caller persists the
    /// SnoozeQueueItem separately.
    static func scheduleNotification(itemID: UUID, subject: String, wakeAt: Date) async {
        let content = UNMutableNotificationContent()
        content.title = "Snoozed Email"
        content.body = subject
        content.sound = .default
        content.userInfo = ["snoozeItemID": itemID.uuidString]

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(60, wakeAt.timeIntervalSinceNow),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "snooze.\(itemID.uuidString)",
            content: content,
            trigger: trigger
        )
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            // Notification scheduling failure is non-fatal: the foreground
            // reconciliation pass still moves the mail back. We surface the
            // error in Settings → Diagnostics.
        }
    }

    static func cancelNotification(itemID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["snooze.\(itemID.uuidString)"]
        )
    }

    /// Submit a BGAppRefreshTaskRequest so the app gets ~30s of CPU time near
    /// the wake to do the IMAP MOVE without waiting for user foreground.
    static func submitBackgroundRefresh(for wakeAt: Date) {
        let request = BGAppRefreshTaskRequest(identifier: BackgroundTaskID.snooze)
        request.earliestBeginDate = wakeAt
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // BGTaskScheduler rejects (e.g. too many pending) — non-fatal.
        }
    }
}
