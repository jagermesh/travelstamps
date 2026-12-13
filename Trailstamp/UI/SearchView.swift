import SwiftUI
import SwiftData

struct SearchView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    @State private var kind: PlaceKind?

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let results = catalog.places(in: scope, homeCountry: home, kind: kind, query: query)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScopeSwitcher(catalog: catalog)
                    chips
                    if results.isEmpty {
                        EmptyStateView(title: "No places found",
                                       message: query.isEmpty ? "Nothing in this category yet." : "Try another spelling or switch to Global.",
                                       systemImage: "magnifyingglass")
                    }
                    PlaceGrid(places: results, visits: visits, catalog: catalog)
                }
                .padding()
            }
            .background(Theme.canvas)
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Search places")
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                chip("All", tint: Theme.ocean, selected: kind == nil) { kind = nil }
                ForEach(PlaceKind.allCases, id: \.self) { k in
                    chip(k.chipTitle, tint: Theme.color(for: k), selected: kind == k) { kind = k }
                }
            }
        }
    }

    private func chip(_ title: String, tint: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(Theme.rounded(.subheadline, weight: .bold))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .background(selected ? tint : tint.opacity(0.18), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
