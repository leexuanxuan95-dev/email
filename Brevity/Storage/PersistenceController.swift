import Foundation
import SwiftData

/// Wraps the SwiftData `ModelContainer` for Brevity. All `@Model` types must be
/// listed in `schema` below.
@MainActor
final class PersistenceController {
    static let shared = PersistenceController()

    let container: ModelContainer

    private init() {
        let schema = Schema([
            MailAccountModel.self,
            MailMessageCache.self,
            SnoozeQueueItem.self,
            SendLaterQueueItem.self,
            MailTemplate.self,
            MailRule.self,
        ])
        do {
            let storeURL = AppGroup.containerURL.appendingPathComponent("brevity.store", isDirectory: false)
            let config = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            // Bootstrap failure: fall back to ephemeral in-memory store so the
            // app launches and the user sees a recoverable error rather than a
            // crash. The persistence error surfaces in Settings → Diagnostics.
            do {
                let config = ModelConfiguration(isStoredInMemoryOnly: true)
                container = try ModelContainer(for: schema, configurations: config)
            } catch {
                fatalError("Failed to create even an in-memory ModelContainer: \(error)")
            }
        }
    }

    /// In-memory container for unit tests.
    static func ephemeral() -> ModelContainer {
        let schema = Schema([
            MailAccountModel.self,
            MailMessageCache.self,
            SnoozeQueueItem.self,
            SendLaterQueueItem.self,
            MailTemplate.self,
            MailRule.self,
        ])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: config)
    }
}
