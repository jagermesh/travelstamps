import SwiftUI
import SwiftData

struct PlaceDetailView: View {
    let place: Place
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entities: [VisitEntity]
    @State private var note = ""
    @State private var inscription = ""
    @State private var date = Date()
    @State private var loaded = false
    @State private var confirmUnvisit = false
    private enum Field { case inscription, note }
    @FocusState private var focus: Field?

    private var visit: Visit? { resolvedVisits(entities)[place.id] }
    private var tint: Color { Theme.color(for: place.kind) }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PlaceArtwork(place: place, visit: visit, style: .hero)
                        .frame(maxWidth: .infinity)
                        .frame(height: 280 + geo.safeAreaInsets.top)
                        .zIndex(1)
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        primaryButton
                        if visit != nil { dateCard; inscriptionCard; noteCard }
                        locationCard
                    }
                    .padding(.horizontal)
                    .padding(.top, visit != nil ? 56 : 0)
                    .padding(.bottom, 24)
                }
            }
            .ignoresSafeArea(edges: .top)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(
            LinearGradient(colors: [tint.opacity(0.22), Theme.canvas], startPoint: .top, endPoint: .center)
                .background(Theme.canvas).ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focus = nil } } }
        .onAppear { syncFields() }
        .onDisappear { commitText() }
        .onChange(of: focus) { _, _ in commitText() }
        .onChange(of: scenePhase) { _, phase in if phase != .active { commitText() } }
        .onChange(of: visit?.id) { _, _ in loaded = false; syncFields() }
        .confirmationDialog("Remove this visit?", isPresented: $confirmUnvisit, titleVisibility: .visible) {
            Button("Mark as not visited", role: .destructive) { loaded = false; focus = nil; store.unmark(placeID: place.id) }
        } message: { Text("The stamp, date, note and inscription for this place will be deleted.") }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(place.name).font(Theme.rounded(.largeTitle, weight: .heavy)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: 8) {
                chip((place.countryCodes.first.map(Flag.emoji) ?? "") + " " + place.countryNames(in: catalog))
                chip(catalog.label(for: place.kind, homeCountry: place.countryCodes.first ?? "", scope: .home))
                let sub = place.subtype.replacingOccurrences(of: "_", with: " ").capitalized
                if !sub.isEmpty { chip(sub) }
            }
        }
    }

    private func chip(_ text: String) -> some View {
        Text(text).font(Theme.rounded(.footnote, weight: .semibold)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(tint.opacity(0.2), in: Capsule())
    }

    @ViewBuilder private var primaryButton: some View {
        if let visit {
            Menu {
                Button(role: .destructive) { confirmUnvisit = true } label: { Label("Mark as not visited", systemImage: "xmark.circle") }
            } label: {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text(visit.visitedAt.map { "Visited on \($0.formatted(.dateTime.day().month(.abbreviated).year()))" } ?? "Visited")
                    Spacer()
                    Image(systemName: "chevron.down").font(.footnote)
                }
                .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.ink)
                .padding().frame(maxWidth: .infinity)
                .background(tint.opacity(0.2), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .accessibilityHint("Opens options, including marking as not visited")
        } else {
            Button { store.markVisited(placeID: place.id) } label: {
                Label("Mark as visited", systemImage: "checkmark.circle")
                    .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding()
                    .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private func card<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.slate)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .foregroundStyle(Theme.ink)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var dateCard: some View {
        card("Date") {
            Toggle("Date unknown", isOn: Binding(
                get: { visit?.visitedAt == nil },
                set: { unknown in store.setDate(placeID: place.id, to: unknown ? nil : date) }))
            if visit?.visitedAt != nil {
                DatePicker("Visited on", selection: Binding(
                    get: { date },
                    set: { date = $0; store.setDate(placeID: place.id, to: $0) }), in: ...Date(), displayedComponents: .date)
            }
        }
    }

    private var inscriptionCard: some View {
        card("Stamp inscription") {
            TextField("A few words for the stamp", text: $inscription)
                .textFieldStyle(.roundedBorder)
                .focused($focus, equals: .inscription)
                .submitLabel(.done)
                .onSubmit { commitText() }
                .onChange(of: inscription) { _, new in
                    if new.count > Inscription.maxLength { inscription = String(new.prefix(Inscription.maxLength)) }
                }
            Text("\(inscription.count)/\(Inscription.maxLength)").font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
        }
    }

    private var noteCard: some View {
        card("Note") {
            TextField("Memories, tips, who came along", text: $note, axis: .vertical)
                .lineLimit(3...8).textFieldStyle(.roundedBorder)
                .focused($focus, equals: .note)
        }
    }

    private var locationCard: some View {
        card("Location") {
            Text(coordinateText).font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
            if let url = mapsURL {
                Link(destination: url) { Label("Open in Maps", systemImage: "map") }
                    .font(Theme.rounded(.subheadline, weight: .semibold))
            }
        }
    }

    /// Writes text edits only when they differ from the stored values (no write while syncing fields in).
    private func commitText() {
        guard loaded, let visit else { return }
        if note != visit.note { store.setNote(placeID: place.id, to: note) }
        let normalized = Inscription.normalize(inscription)
        if normalized != visit.inscription { store.setInscription(placeID: place.id, to: inscription) }
    }

    private func syncFields() {
        guard !loaded, let visit else { return }
        note = visit.note
        inscription = visit.inscription
        date = visit.visitedAt ?? Date()
        loaded = true
    }

    private var coordinateText: String {
        let lat = place.latitude, lon = place.longitude
        return String(format: "%.4f° %@, %.4f° %@", abs(lat), lat >= 0 ? "N" : "S", abs(lon), lon >= 0 ? "E" : "W")
    }

    private var mapsURL: URL? {
        var c = URLComponents(string: "https://maps.apple.com/")
        c?.queryItems = [URLQueryItem(name: "ll", value: "\(place.latitude),\(place.longitude)"),
                         URLQueryItem(name: "q", value: place.name)]
        return c?.url
    }
}
