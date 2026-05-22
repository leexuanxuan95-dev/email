import SwiftUI

struct SnoozeSheet: View {
    let message: DemoMessage
    let onSelect: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var customDate: Date = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var showCustom = false

    var body: some View {
        NavigationStack {
            List {
                Section("Quick picks") {
                    ForEach(SnoozeScheduler.Quick.allCases, id: \.self) { quick in
                        Button {
                            onSelect(quick.wakeDate())
                        } label: {
                            HStack {
                                Image(systemName: quick.icon)
                                    .foregroundStyle(.purple)
                                    .frame(width: 28)
                                VStack(alignment: .leading) {
                                    Text(quick.label)
                                    Text(quick.detail(from: Date()))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .contentShape(Rectangle())
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section {
                    DisclosureGroup("Custom date and time", isExpanded: $showCustom) {
                        DatePicker("Wake at", selection: $customDate, in: Date()...)
                        Button {
                            onSelect(customDate)
                        } label: {
                            HStack {
                                Spacer()
                                Text("Snooze until selected time")
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets())
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Snooze")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

extension SnoozeScheduler.Quick: CaseIterable {
    public static var allCases: [SnoozeScheduler.Quick] {
        [.oneHour, .tonight, .tomorrowMorning, .thisWeekend, .nextWeek]
    }

    var label: String {
        switch self {
        case .oneHour: "In 1 hour"
        case .tonight: "Tonight at 8 PM"
        case .tomorrowMorning: "Tomorrow at 9 AM"
        case .thisWeekend: "This Saturday at 9 AM"
        case .nextWeek: "Next Monday at 9 AM"
        }
    }

    var icon: String {
        switch self {
        case .oneHour: "clock"
        case .tonight: "moon.stars"
        case .tomorrowMorning: "sunrise"
        case .thisWeekend: "sun.haze"
        case .nextWeek: "calendar"
        }
    }

    func detail(from now: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: self.wakeDate(from: now))
    }
}
