import SwiftUI

/// The one place-scope control (Journey, Explore, Awards): Home country, the last three other countries, Worldwide,
/// and "Choose another country…". The choice is shared by every tab and the map.
struct ScopeSwitcher: View {
    let catalog: Catalog
    /// A 44 pt round button (the flag, or a globe for Worldwide) for the right of a search field; the default is the full-width row.
    var compact = false
    @Environment(AppSettings.self) private var settings
    @State private var showPicker = false
    @State private var countries: [CountryProfile] = []

    private func scopeCode(_ choice: ScopeChoice) -> String { if case .country(let c) = choice { c } else { "" } }
    private func name(_ code: String) -> String { catalog.profile(for: code)?.name ?? code }
    private func label(_ code: String) -> String { "\(Flag.emoji(code)) \(name(code))" }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let choice = settings.scopeChoice
        let recents = settings.recents(in: catalog)
        let title: String = {
            switch choice {
            case .home: return label(home)
            case .worldwide: return "\u{1F30D} Worldwide"
            case .country(let code): return label(catalog.profile(for: code) != nil ? code : home)
            }
        }()
        Menu {
            Button { settings.setScope(.home, catalog: catalog) } label: {
                Label(label(home), systemImage: choice == .home ? "checkmark" : "house")
            }
            .accessibilityLabel("\(name(home)), Home country")
            ForEach(recents, id: \.self) { code in
                Button { settings.setScope(.country(code), catalog: catalog) } label: {
                    Label(label(code), systemImage: choice == .country(code) ? "checkmark" : "clock")
                }
            }
            Button { settings.setScope(.worldwide, catalog: catalog) } label: {
                Label("Worldwide", systemImage: choice == .worldwide ? "checkmark" : "globe")
            }
            Divider()
            Button { showPicker = true } label: { Label("Choose another country…", systemImage: "magnifyingglass") }
        } label: {
            if compact {
                Group {
                    if choice == .worldwide { Image(systemName: "globe").font(.title3).foregroundStyle(Theme.accent) }
                    else { Text(Flag.emoji(choice == .home ? home : (catalog.profile(for: scopeCode(choice)) != nil ? scopeCode(choice) : home))).font(.title2) }
                }
                .frame(width: 44, height: 44)
                .background(Theme.surface, in: Circle())
                .contentShape(Circle())
            } else {
            HStack {
                Text(title).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                Spacer(minLength: 6)
                Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(Theme.slate)
            }
            .padding(.horizontal, 12).frame(minHeight: 44)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.controlRadius, style: .continuous))
            }
        }
        .accessibilityLabel("Showing: \(title)")
        .accessibilityHint("Choose which country to show")
        .sheet(isPresented: $showPicker) {
            CountryPicker(countries: countries) { settings.setScope(.country($0.countryCode), catalog: catalog); showPicker = false }
        }
        .task(id: showPicker) {
            guard showPicker, countries.isEmpty else { return }
            let catalog = catalog
            let codes = await Task.detached(priority: .utility) {
                Set(catalog.places.filter { !$0.retired && !$0.umbrella }.flatMap(\.countryCodes))
            }.value
            countries = catalog.countries.filter { codes.contains($0.countryCode) }.sorted { $0.name < $1.name }
        }
    }
}

/// Searchable list of every country that has places.
struct CountryPicker: View {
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
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.canvas)
            .navigationTitle("Country")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search countries")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
