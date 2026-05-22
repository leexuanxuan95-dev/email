import SwiftUI

enum GestureAction: String, CaseIterable, Sendable, Identifiable {
    case archive, snooze, markRead, star, delete, none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .archive: "Archive"
        case .snooze: "Snooze"
        case .markRead: "Mark Read"
        case .star: "Star"
        case .delete: "Delete"
        case .none: "Off"
        }
    }

    var icon: String {
        switch self {
        case .archive: "archivebox"
        case .snooze: "clock"
        case .markRead: "envelope.open"
        case .star: "star"
        case .delete: "trash"
        case .none: "circle.slash"
        }
    }
}

struct GestureSettingsView: View {
    @AppStorage("brevity.gesture.leftShort") private var leftShort: String = GestureAction.snooze.rawValue
    @AppStorage("brevity.gesture.leftLong") private var leftLong: String = GestureAction.markRead.rawValue
    @AppStorage("brevity.gesture.rightShort") private var rightShort: String = GestureAction.archive.rawValue
    @AppStorage("brevity.gesture.rightLong") private var rightLong: String = GestureAction.delete.rawValue

    var body: some View {
        Form {
            Section("Left swipe") {
                gesturePicker("Short swipe", selection: $leftShort)
                gesturePicker("Long swipe", selection: $leftLong)
            }
            Section("Right swipe") {
                gesturePicker("Short swipe", selection: $rightShort)
                gesturePicker("Long swipe", selection: $rightLong)
            }
            Section {
                EmptyView()
            } footer: {
                Text("Left and right swipes each have a short and a long variant. The long swipe fires when you sweep past the entire row.")
            }
        }
        .navigationTitle("Swipe gestures")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func gesturePicker(_ label: String, selection: Binding<String>) -> some View {
        Picker(label, selection: selection) {
            ForEach(GestureAction.allCases) { action in
                Label(action.label, systemImage: action.icon).tag(action.rawValue)
            }
        }
    }
}
