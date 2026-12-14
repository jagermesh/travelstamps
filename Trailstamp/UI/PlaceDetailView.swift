import SwiftUI
import SwiftData

struct PlaceDetailView: View {
    let place: Place
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Environment(DetailsLoader.self) private var detailsLoader
    @State private var details: PlaceDetails?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entities: [VisitEntity]
    @State private var note = ""
    @State private var date = Date()
    @State private var loaded = false
    @State private var confirmingUnvisit = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private enum Field { case note }
    @FocusState private var focus: Field?

    private var visit: Visit? { resolvedVisits(entities)[place.id] }
    private var tint: Color { Theme.color(for: place.kind) }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PlaceArtwork(place: place, visit: visit, style: .hero)
                        .frame(height: max(240, geo.size.width * 0.75) + geo.safeAreaInsets.top)
                    VStack(alignment: .leading, spacing: 18) {
                        header
                        primaryButton
                        if visit != nil {
                            dateCard
                        }
                        locationCard
                        // Order: About, Facts, Contact, then the visit Notes, then Sources.
                        ForEach([PlaceDetailsSection.Piece.about, .facts, .contact], id: \.self) {
                            PlaceDetailsSection(piece: $0, place: place, details: details, accent: tint)
                        }
                        if visit != nil { noteCard }
                        PlaceDetailsSection(piece: .sources, place: place, details: details, accent: tint)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 24)
                }
            }
            .ignoresSafeArea(edges: .top)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        // The system bar is hidden: on iOS 26 a toolbar item is wrapped in a glass capsule, so the back button is drawn here.
        .toolbar(.hidden, for: .navigationBar)
        .background(SwipeBackEnabler())
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.15), lineWidth: 0.5))
                    .environment(\.colorScheme, .dark)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")
            .padding(12)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focus = nil } }
        }
        .task { details = await detailsLoader.details(for: place.id) }
        .onAppear { syncFields() }
        .onDisappear { commitText() }
        .onChange(of: focus) { _, _ in commitText() }
        .onChange(of: scenePhase) { _, phase in if phase != .active { commitText() } }
        .onChange(of: visit?.id) { _, _ in loaded = false; syncFields() }
        .onChange(of: visit == nil) { _, _ in confirmingUnvisit = false }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(place.name).font(Theme.rounded(.largeTitle, weight: .heavy)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: 8) {
                ForEach(place.allRegions.filter { $0 != place.countryNames(in: catalog) }, id: \.self) { region in
                    chip(region, color: Theme.ink)
                }
                chip((place.countryCodes.first.map(Flag.emoji) ?? "") + " " + place.countryNames(in: catalog), color: Theme.ink)
                chip(place.typeLabel, color: place.typeColor)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(([place.typeLabel] + place.allRegions + [place.countryNames(in: catalog)]).joined(separator: ", "))
        }
    }

    private func chip(_ text: String, color: Color) -> some View {
        Text(text).font(Theme.rounded(.footnote, weight: .semibold)).foregroundStyle(color)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(tint.opacity(0.12), in: Capsule())
    }

    /// One rounded bar: "Mark as visited", or the visited status which morphs into [question | Yes | No].
    @ViewBuilder private var primaryButton: some View {
        if let visit {
            ZStack {
                if confirmingUnvisit {
                    HStack(spacing: 0) {
                        Text("Mark as not visited?")
                            .font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 14).frame(maxWidth: .infinity, alignment: .leading)
                        segmentDivider
                        Button { setConfirming(false); loaded = false; focus = nil; store.unmark(placeID: place.id) } label: {
                            Text("Yes").font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.danger)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                        segmentDivider
                        Button { setConfirming(false) } label: {
                            Text("No").font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.ink)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                    }
                    .transition(.opacity)
                } else {
                    Button { setConfirming(true) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(visit.visitedAt.map { "Visited on \($0.formatted(.dateTime.day().month(.abbreviated).year()))" } ?? "Visited")
                                    .font(Theme.rounded(.headline, weight: .bold))
                                Text("Mark as not visited").font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
                            }
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .accessibilityHint("Asks to confirm before removing this visit")
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
            Button { store.markVisited(placeID: place.id) } label: {
                Label("Mark as visited", systemImage: "checkmark.circle")
                    .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.paper)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(Theme.artEvergreen, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private var segmentDivider: some View {
        Rectangle().fill(Theme.slate.opacity(0.35)).frame(width: 1).padding(.vertical, 12)
    }

    private func setConfirming(_ value: Bool) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { confirmingUnvisit = value }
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

    /// Notes card: a native-looking TextEditor on the card background with an overlay placeholder.
    private var noteCard: some View {
        card("Notes") {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $note)
                    .scrollContentBackground(.hidden)
                    .focused($focus, equals: .note)
                    .frame(minHeight: 110)
                    .padding(.horizontal, -5).padding(.vertical, -8)
                if note.isEmpty {
                    Text("Memories, tips, who came along")
                        .foregroundStyle(Theme.slate).allowsHitTesting(false)
                }
            }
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
    }

    private func syncFields() {
        guard !loaded, let visit else { return }
        note = visit.note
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

/// Keeps the edge-swipe back gesture working while the system navigation bar is hidden.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
    final class Controller: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let pop = navigationController?.interactivePopGestureRecognizer else { return }
            pop.delegate = nil
            pop.isEnabled = true
        }
    }
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}
}
