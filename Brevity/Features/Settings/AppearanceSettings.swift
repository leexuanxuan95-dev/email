import SwiftUI

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

enum DensityMode: String, CaseIterable, Identifiable {
    case compact, standard, comfortable
    var id: String { rawValue }
    var label: String {
        switch self {
        case .compact: "Compact"
        case .standard: "Standard"
        case .comfortable: "Comfortable"
        }
    }
}

struct AppearanceSettingsView: View {
    @AppStorage("brevity.appearance") private var appearance: String = AppearanceMode.system.rawValue
    @AppStorage("brevity.density") private var density: String = DensityMode.standard.rawValue
    @AppStorage("brevity.showAvatars") private var showAvatars: Bool = true
    @AppStorage("brevity.showCategoryChips") private var showCategoryChips: Bool = true

    var body: some View {
        Form {
            Section("Theme") {
                Picker("Appearance", selection: $appearance) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.label).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section("Density") {
                Picker("List density", selection: $density) {
                    ForEach(DensityMode.allCases) { mode in
                        Text(mode.label).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section {
                Toggle("Show sender avatars", isOn: $showAvatars)
                Toggle("Show category chips", isOn: $showCategoryChips)
            } header: {
                Text("Inbox rows")
            } footer: {
                Text("Turn off avatars or chips for a denser inbox. Preferences apply immediately.")
            }
        }
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }
}
