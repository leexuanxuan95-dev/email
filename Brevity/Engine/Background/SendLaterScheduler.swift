import Foundation
import BackgroundTasks

/// Coordinates Send Later. Drafts are persisted as `.eml` files in the App
/// Group `Outbox/` directory; a `SendLaterQueueItem` row tracks the schedule
/// + state. On wake, the scheduler picks up due items and hands them to
/// `SMTPClient`.
///
/// Retry policy uses exponential backoff: 30s → 5min → 30min → 4h → fail
/// (matches CONCEPT §6.5).
@MainActor
struct SendLaterScheduler {

    /// Backoff sequence in seconds for retry attempts 1..N. Beyond N we mark
    /// the item failed and surface in UI.
    static let backoff: [TimeInterval] = [30, 300, 1_800, 14_400]

    /// Compute the next retry deadline given attempt count.
    static func nextRetryDate(attemptCount: Int, from now: Date = Date()) -> Date? {
        guard attemptCount < backoff.count else { return nil }
        return now.addingTimeInterval(backoff[attemptCount])
    }

    /// Submit a BGProcessingTaskRequest near the scheduled time. Processing
    /// tasks (as opposed to AppRefresh) have a longer wall-clock budget which
    /// suits the indeterminate latency of SMTP submission.
    static func submitBackgroundProcessing(for scheduledAt: Date) {
        let request = BGProcessingTaskRequest(identifier: BackgroundTaskID.sendLater)
        request.earliestBeginDate = scheduledAt
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // Non-fatal — UI will retry on next foreground.
        }
    }
}
