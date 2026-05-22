import SwiftUI

struct SearchView: View {
    @State private var store = DemoMessageStore.shared
    @State private var query: String = ""

    var body: some View {
        NavigationStack {
            List {
                if results.isEmpty {
                    if query.isEmpty {
                        ContentUnavailableView(
                            "Search your mail",
                            systemImage: "magnifyingglass",
                            description: Text("Find by sender, subject, or any word in the message body. Cross-account search is included with Pro.")
                        )
                    } else {
                        ContentUnavailableView(
                            "No results for '\(query)'",
                            systemImage: "magnifyingglass",
                            description: Text("Try a shorter query or check a different category.")
                        )
                    }
                } else {
                    ForEach(results) { message in
                        NavigationLink(value: message.id) {
                            MessageRowView(message: message)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Search")
            .navigationDestination(for: String.self) { id in
                if let message = store.messages.first(where: { $0.id == id }) {
                    MessageView(message: message)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search mail")
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
        }
    }

    private var results: [DemoMessage] {
        store.search(query).sorted(by: { $0.date > $1.date })
    }
}
