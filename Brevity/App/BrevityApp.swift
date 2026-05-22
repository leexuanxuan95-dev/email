import SwiftUI

@main
struct BrevityApp: App {
    @State private var router = AppRouter()

    init() {
        ReviewMode.shared.activateIfRequested(arguments: CommandLine.arguments)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .preferredColorScheme(nil)
        }
    }
}
