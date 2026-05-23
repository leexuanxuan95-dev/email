import Foundation

/// Centralized identifiers for `BGTaskScheduler` tasks. These must match the
/// `BGTaskSchedulerPermittedIdentifiers` array in Info.plist exactly — adding
/// a new one means updating both this file and Info.plist.
enum BackgroundTaskID {
    static let sync = "app.brevity.sync"
    static let sendLater = "app.brevity.sendlater"
    static let snooze = "app.brevity.snooze"
}
