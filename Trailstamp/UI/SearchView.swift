import SwiftUI
import SwiftData

/// Which part of the world Explore shows. Resolved only through `Catalog.places(in:homeCountry:kind:query:)`.
private enum CountrySelection: Hashable {
    case home
    case worldwide
    case country(String)
}

struct SearchView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    @State private var selection: CountrySelection = .home
    @State private var kind: PlaceKind?
    /// True once the user picked a chip (including All); until then the first group is selected.
    @State private var kindChosen = false
    /// Group filter over the results of a non-empty query (nil = all groups).
    @State private var queryKind: PlaceKind?
    @State private var groups: [PlaceKind]?
    @State private var counts: [PlaceKind: Int] = [:]
    @State private var countries: [CountryProfile] = []
    @State private var showCountryPicker = false
    @State private var summary: (id: SummaryID, value: ProgressSummary, suggestions: [Place])?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// What the category rows were computed for (country selection and visit fingerprint).
    private struct SummaryID: Hashable { let scope: Scope; let home: String; let keys: Set<VisitKey> }
    @State private var found: (request: PlaceQuery, places: [Place])?

    private func target(home: String) -> (scope: Scope, home: String) {
        switch selection {
        case .home: return (.home, home)
        case .worldwide: return (.global, home)
        case .country(let code): return (.home, code)
        }
    }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let t = target(home: home)
        let summaryID = SummaryID(scope: t.scope, home: t.home, keys: Set(visits.values.map(\.key)))
        let visitList = Array(visits.values)
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // A non-empty query searches every group of the selected country; the chips then filter those results by group.
        let request = PlaceQuery(scope: t.scope, home: t.home, kind: text.isEmpty ? kind : nil, text: text,
                                featuredOnly: text.isEmpty)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    searchField
                    countryMenu(home: home)
                    if text.isEmpty { categories(t: t, id: summaryID) .transition(.opacity) }
                    if !text.isEmpty, let found, found.request.text == text, !found.places.isEmpty {
                        queryChips(found.places).transition(.opacity)
                    }
                    // The empty screen is only the category rows; results appear once the user types.
                    if text.isEmpty {
                        EmptyView()
                    } else if let found, groups != nil {
                        let stale = found.request != request
                        if stale { ProgressView().frame(maxWidth: .infinity) }
                        if shown(found, text: text).isEmpty && !stale {
                            EmptyStateView(title: "No places found",
                                           message: request.text.isEmpty ? "Nothing in this category yet." : "Try another spelling or pick another country.",
                                           systemImage: "magnifyingglass")
                        }
                        PagedPlaceGrid(places: shown(found, text: text), visits: visits, catalog: catalog)
                            .opacity(stale ? 0.5 : 1)
                    } else {
                        LoadingRow()
                    }
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .screenHeader("Explore")
            .toolbar(.hidden, for: .navigationBar)
            // The groups available for the chosen country; the first one is selected until the user chooses.
            .task(id: "\(t.scope.rawValue)|\(t.home)") {
                let (scope, code) = (t.scope, t.home)
                let catalog = catalog
                // Counts use the public `places` filter per group (cached per selection by this task id).
                let (present, perKind) = await Task.detached(priority: .userInitiated) { () -> ([PlaceKind], [PlaceKind: Int]) in
                    var counts: [PlaceKind: Int] = [:]
                    for k in PlaceKind.allCases {
                        let n = catalog.places(in: scope, homeCountry: code, kind: k, query: "", featuredOnly: true).count
                        if n > 0 { counts[k] = n }
                    }
                    return (PlaceKind.allCases.filter { counts[$0] != nil }, counts)
                }.value
                if Task.isCancelled { return }
                counts = perKind
                groups = present
                if !kindChosen || (kind != nil && !present.contains(kind!)) { kind = present.first }
            }
            .task(id: request) {
                guard groups != nil else { return }
                if let result = await PlaceQuery.run(request, catalog: catalog) { found = (request, result) }
            }
            .task {
                let catalog = catalog
                let codes = await Task.detached(priority: .utility) {
                    Set(catalog.places.filter { !$0.retired }.flatMap(\.countryCodes))
                }.value
                countries = catalog.countries.filter { codes.contains($0.countryCode) }.sorted { $0.name < $1.name }
            }
            .sheet(isPresented: $showCountryPicker) {
                CountryPicker(countries: countries) { selection = .country($0.countryCode); showCountryPicker = false }
            }
            .onChange(of: text) { _, _ in queryKind = nil }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: text.isEmpty)
            .task(id: summaryID) {
                let catalog = catalog
                let (value, suggested) = await Task.detached(priority: .userInitiated) { () -> (ProgressSummary, [Place]) in
                    let value = Progress.summary(catalog: catalog, visits: visitList, scope: summaryID.scope, homeCountry: summaryID.home)
                    // Popular (featured) places not yet visited, for the selected country.
                    let top = catalog.popular(in: summaryID.scope, homeCountry: summaryID.home, kind: nil, limit: 6,
                                              excluding: Set(visitList.map(\.placeID)))
                    return (value, top)
                }.value
                if !Task.isCancelled { summary = (summaryID, value, suggested) }
            }
            .navigationDestination(for: GroupRoute.self) { GroupListView(catalog: catalog, kind: $0.kind) }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
    }

    /// One row per group: featured-only progress (Progress.summary), opens the full group list.
    @ViewBuilder
    private func categories(t: (scope: Scope, home: String), id: SummaryID) -> some View {
        if let summary, summary.id.scope == id.scope, summary.id.home == id.home {
            VStack(alignment: .leading, spacing: 12) {
                Text("Explore by category").font(.title3.bold()).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(summary.value.kinds, id: \.kind) { progress in
                        categoryRow(progress, t: t)
                        if progress.kind != summary.value.kinds.last?.kind {
                            Divider().overlay(Theme.line).padding(.leading, 68)
                        }
                    }
                }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
            }
            .opacity(summary.id == id ? 1 : 0.5)
            if !summary.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Suggested places").font(.title3.bold()).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    PlaceList(places: summary.suggestions, visits: [:], catalog: catalog)
                }
                .opacity(summary.id == id ? 1 : 0.5)
            }
        }
    }

    private func categoryRow(_ progress: KindProgress, t: (scope: Scope, home: String)) -> some View {
        NavigationLink(value: GroupRoute(kind: progress.kind)) {
            HStack(spacing: 12) {
                GroupEmblem(kind: progress.kind)
                VStack(alignment: .leading, spacing: 6) {
                    Text(catalog.label(for: progress.kind, homeCountry: t.home, scope: t.scope))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    ProgressBar(value: Double(progress.visited), total: Double(progress.total),
                                tint: Theme.color(for: progress.kind))
                    Text("\(progress.visited) of \(progress.total) visited")
                        .font(.caption).foregroundStyle(Theme.slate)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.slate)
                    .accessibilityHidden(true)
            }
            .padding(14).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func name(of code: String) -> String { catalog.profile(for: code)?.name ?? code }

    private func countryTitle(home: String) -> String {
        switch selection {
        case .home: return "\(Flag.emoji(home)) \(name(of: home))"
        case .worldwide: return "🌍 Worldwide"
        case .country(let code): return "\(Flag.emoji(code)) \(name(of: code))"
        }
    }

    private func countryMenu(home: String) -> some View {
        Menu {
            Button { selection = .home } label: { Label("\(Flag.emoji(home)) \(name(of: home)) (home)", systemImage: selection == .home ? "checkmark" : "house") }
            Button { selection = .worldwide } label: { Label("Worldwide", systemImage: selection == .worldwide ? "checkmark" : "globe") }
            Button { showCountryPicker = true } label: { Label("Choose another country…", systemImage: "magnifyingglass") }
        } label: {
            HStack {
                Text(countryTitle(home: home)).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Theme.slate)
            }
            .padding(.horizontal, 12).frame(minHeight: 44)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .accessibilityLabel("Country: \(countryTitle(home: home))")
        .accessibilityHint("Choose which country to explore")
    }

    /// In-content search field (the navigation bar is hidden on root tabs, so `.searchable` is not available).
    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.slate).accessibilityHidden(true)
            TextField("Search places, states, countries", text: $query)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityLabel("Search places, states, countries")
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.slate) }
                    .buttonStyle(.plain).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 2).frame(minHeight: 44)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    /// The found places narrowed to the chosen group (only for a non-empty query).
    private func shown(_ found: (request: PlaceQuery, places: [Place]), text: String) -> [Place] {
        guard !text.isEmpty, let queryKind, found.request.text == text else { return found.places }
        return found.places.filter { $0.kind == queryKind }
    }

    /// Group chips for a non-empty query: "All" first, then each group present in the results with its count.
    private func queryChips(_ places: [Place]) -> some View {
        var perKind: [PlaceKind: Int] = [:]
        for p in places { perKind[p.kind, default: 0] += 1 }
        let present = PlaceKind.allCases.filter { perKind[$0] != nil }
        let active = queryKind.flatMap { perKind[$0] != nil ? $0 : nil }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                chip("All \(places.count.formatted())", tint: Theme.ocean, selected: active == nil) { queryKind = nil }
                ForEach(present, id: \.self) { k in
                    chip("\(k.chipTitle) \((perKind[k] ?? 0).formatted())", tint: Theme.color(for: k), selected: active == k) { queryKind = k }
                }
            }
        }
    }
    private func chip(_ title: String, tint: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(Theme.rounded(.subheadline, weight: .bold))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .foregroundStyle(selected ? Theme.paper : Theme.ink)
                .background(selected ? Theme.artEvergreen : tint.opacity(0.13), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Searchable list of every country that has places.
private struct CountryPicker: View {
    let countries: [CountryProfile]
    let onPick: (CountryProfile) -> Void
    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            let needle = Catalog.fold(text.trimmingCharacters(in: .whitespacesAndNewlines))
            List(countries.filter { needle.isEmpty || Catalog.fold($0.name).contains(needle) }, id: \.countryCode) { c in
                Button { onPick(c) } label: {
                    Text("\(Flag.emoji(c.countryCode)) \(c.name)").foregroundStyle(Theme.ink)
                }
                .listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.canvas)
            .navigationTitle("Country")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search countries")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
