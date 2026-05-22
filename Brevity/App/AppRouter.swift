import SwiftUI
import Observation

@MainActor
@Observable
final class AppRouter {
    enum Destination: Hashable {
        case onboarding
        case inbox
        case settings
    }

    var root: Destination = .onboarding
    var path = NavigationPath()

    func go(_ destination: Destination) {
        root = destination
        path = NavigationPath()
    }
}
