import SwiftUI

struct SendLaterSheet: View {
    let onSelect: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var customDate: Date = Calendar.current.date(byAdding: .hour, value: 12, to: Date()) ?? Date()
    @State private var showCustom = false

    var body: some View {
        NavigationStack {
            List {
                Section("Quick picks") {
                    ForEach(SendLaterQuick.allCases, id: \.self) { quick in
                        Button {
                            onSelect(quick.targetDate())
                        } label: {
                            HStack {
                                Image(systemName: quick.icon)
                                    .foregroundStyle(.indigo)
                                    .frame(width: 28)
                                VStack(alignment: .leading) {
                                    Text(quick.label)
                                    Text(quick.detail())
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
                        DatePicker("Send at", selection: $customDate, in: Date()...)
                        Button {
                            onSelect(customDate)
                        } label: {
                            HStack {
                                Spacer()
                                Text("Send at selected time")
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
            .navigationTitle("Send Later")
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

enum SendLaterQuick: CaseIterable {
    case tonightAt8
    case tomorrowAt8
    case mondayAt8

    var label: String {
        switch self {
        case .tonightAt8: "Tonight at 8 PM"
        case .tomorrowAt8: "Tomorrow at 8 AM"
        case .mondayAt8: "Monday at 8 AM"
        }
    }

    var icon: String {
        switch self {
        case .tonightAt8: "moon.stars"
        case .tomorrowAt8: "sunrise"
        case .mondayAt8: "calendar"
        }
    }

    func targetDate(from now: Date = Date(), calendar: Calendar = .current) -> Date {
        var c = calendar.dateComponents([.year, .month, .day], from: now)
        switch self {
        case .tonightAt8:
            c.hour = 20; c.minute = 0
            let target = calendar.date(from: c) ?? now
            return target > now ? target : target.addingTimeInterval(86_400)
        case .tomorrowAt8:
            var next = calendar.date(byAdding: .day, value: 1, to: now) ?? now
            c = calendar.dateComponents([.year, .month, .day], from: next)
            c.hour = 8; c.minute = 0
            next = calendar.date(from: c) ?? next
            return next
        case .mondayAt8:
            var probe = now
            while calendar.component(.weekday, from: probe) != 2 {
                probe = calendar.date(byAdding: .day, value: 1, to: probe) ?? probe
            }
            c = calendar.dateComponents([.year, .month, .day], from: probe)
            c.hour = 8; c.minute = 0
            return calendar.date(from: c) ?? probe
        }
    }

    func detail() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: targetDate())
    }
}
