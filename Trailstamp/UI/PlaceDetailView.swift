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
    @State private var showingDatePicker = false
    @State private var draftDate = Date()
    @State private var moment = MarkMoment()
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
                        .overlay(alignment: .bottom) { markMomentOverlay }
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
            .simultaneousGesture(TapGesture().onEnded { moment.dismissBanners() })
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
        // Above the back button; hit testing is off while no banner is showing.
        .overlay(alignment: .top) { MilestoneBanners(moment: moment) }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focus = nil } }
        }
        .sheet(isPresented: $showingDatePicker) { datePickerSheet }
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
                            .font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(.white)
                            .padding(.horizontal, 14).frame(maxWidth: .infinity, alignment: .leading)
                        segmentDivider
                        Button { setConfirming(false); loaded = false; focus = nil; store.unmark(placeID: place.id) } label: {
                            Text("Yes").font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                        segmentDivider
                        Button { setConfirming(false) } label: {
                            Text("No").font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                    }
                    .transition(.opacity)
                } else {
                    HStack(spacing: 8) {
                        Text(visit.visitedAt.map { "Visited on \($0.formatted(.dateTime.day().month(.abbreviated).year()))" } ?? "Visited")
                            .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button { setConfirming(true) } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 28))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove visit")
                        .accessibilityHint("Asks to confirm before removing this visit")
                    }
                    .padding(.leading, 16).padding(.trailing, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(confirmingUnvisit ? Color(red: 0.69, green: 0.23, blue: 0.23) : Theme.actionFill,  // visited = badge blue; muted red only while confirming
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: confirmingUnvisit)
        } else {
            Button {
                moment.mark(place, visitedBefore: Set(resolvedVisits(entities).keys), catalog: catalog, store: store)
            } label: {
                Label("Mark as visited", systemImage: "checkmark.circle")
                    .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(Theme.actionFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    /// The pressed stamp and milestone chips over the bottom of the hero picture.
    private var markMomentOverlay: some View {
        ZStack(alignment: .bottomTrailing) {
            if moment.stampedPlaceID == place.id, let visit {
                MarkedStamp(place: place, visit: visit, catalog: catalog)
                    .padding(.trailing, 14).padding(.bottom, 12)
                    .transition(.opacity)
            }
        }
        // Explicit full-size frame so the stamp is pinned bottom-right, independent of its own size and transforms.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .animation(.easeOut(duration: 0.25), value: moment.stampedPlaceID)
        .onChange(of: visit == nil) { _, gone in if gone { moment.unmarked() } }
        .onDisappear { moment.cancel() }
    }

    private var segmentDivider: some View {
        Rectangle().fill(Color.white.opacity(0.4)).frame(width: 1).padding(.vertical, 12)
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
                Button {
                    draftDate = date
                    showingDatePicker = true
                } label: {
                    HStack(spacing: 8) {
                        Text("Visited on")
                        Spacer(minLength: 8)
                        Text(date.formatted(date: .abbreviated, time: .omitted)).foregroundStyle(Theme.slate)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Visited on, \(date.formatted(date: .long, time: .omitted))")
                .accessibilityAddTraits(.isButton)
            }
        }
    }

    /// Bottom sheet with a graphical calendar; the date is saved only on Done.
    private var datePickerSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    DatePicker("Visited on", selection: $draftDate, in: ...Date(), displayedComponents: .date)
                        .datePickerStyle(.graphical).labelsHidden()
                    Button("Today") { draftDate = Date() }
                        .buttonStyle(.bordered).tint(Theme.accent)
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
            .background(Theme.canvas)
            .navigationTitle("Visited on").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showingDatePicker = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        date = draftDate
                        store.setDate(placeID: place.id, to: draftDate)
                        showingDatePicker = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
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
