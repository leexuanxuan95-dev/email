import SwiftUI

@main
struct BrevityApp: App {
    @State private var router = AppRouter()
    @State private var storeKit = StoreKitController.shared
    @State private var entitlements = EntitlementsStore.shared
    @AppStorage("brevity.appearance") private var appearanceRaw: String = AppearanceMode.system.rawValue

    init() {
        ReviewMode.shared.activateIfRequested(arguments: CommandLine.arguments)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .preferredColorScheme(AppearanceMode(rawValue: appearanceRaw)?.colorScheme)
                .task {
                    await storeKit.loadProducts()
                    entitlements.refresh(from: storeKit.purchasedProductIDs)
                }
                .onChange(of: storeKit.purchasedProductIDs) { _, newValue in
                    entitlements.refresh(from: newValue)
                }
        }
    }
}
