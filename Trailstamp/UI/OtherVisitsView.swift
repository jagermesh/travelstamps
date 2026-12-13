import SwiftUI
import SwiftData

/// Visits whose place is missing from this catalog version, or has been retired. Each can be removed.
struct OtherVisitsView: View {
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Query private var entities: [VisitEntity]
    @State private var pending: Visit?

    private var others: [Visit] {
        resolvedVisits(entities).values
            .filter { catalog.place(id: $0.placeID) == nil || catalog.place(id: $0.placeID)?.retired == true }
            .sorted { $0.placeID < $1.placeID }
    }

    private func title(_ v: Visit) -> String {
        catalog.place(id: v.placeID)?.name ?? "Unknown place (update the app)"
    }

    var body: some View {
        List {
            if others.isEmpty {
                EmptyStateView(title: "No other visits").listRowBackground(Color.clear)
            }
            ForEach(others) { v in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(v)).font(Theme.rounded(.body, weight: .medium))
                        Text(v.visitedAt.map { $0.formatted(.dateTime.day().month().year()) } ?? "Date unknown")
                            .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    }
                    Spacer()
                    Button(role: .destructive) { pending = v } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless).accessibilityLabel("Remove visit to \(title(v))")
                }
                .foregroundStyle(Theme.ink)
                .listRowBackground(Theme.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.canvas)
        .navigationTitle("Other visits")
        .confirmationDialog("Remove this visit?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible) {
            Button("Remove visit", role: .destructive) { if let p = pending { store.unmark(placeID: p.placeID) }; pending = nil }
        } message: { Text("This deletes the stamp, date, note and inscription. It cannot be undone.") }
    }
}
