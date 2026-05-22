import Foundation

/// Centralized identifiers for `BGTaskScheduler` tasks. These must match the
/// `BGTaskSchedulerPermittedIdentifiers` array in Info.plist exactly — adding
/// a new one means updating both this file and Info.plist.
enum BackgroundTaskID {
    static let sync = "com.atrium.brevity.sync"
    static let sendLater = "com.atrium.brevity.sendlater"
    static let snooze = "com.atrium.brevity.snooze"
}
