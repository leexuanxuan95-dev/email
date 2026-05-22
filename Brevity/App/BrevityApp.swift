import SwiftUI

@main
struct BrevityApp: App {
    @State private var router = AppRouter()
    @State private var storeKit = StoreKitController.shared
    @State private var entitlements = EntitlementsStore.shared

    init() {
        ReviewMode.shared.activateIfRequested(arguments: CommandLine.arguments)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .preferredColorScheme(nil)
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
