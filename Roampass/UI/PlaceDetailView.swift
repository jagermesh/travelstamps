import SwiftUI
import SwiftData

struct PlaceDetailView: View {
    let place: Place
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(DetailsLoader.self) private var detailsLoader
    @Environment(StoryLoader.self) private var storyLoader
    @State private var details: PlaceDetails?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entities: [VisitEntity]
    @State private var note = ""
    @State private var date = Date()
    @State private var loaded = false
    @State private var confirmingUnvisit = false
    @State private var showingDatePicker = false
    @State private var draftDate = Date()
    @State private var moment = MarkMoment()
    @State private var heroPage = 0
    @State private var showingViewer = false
    @State private var preparingShare = false
    @State private var showingPlaceShare = false
    @Environment(CheckInService.self) private var checkInService
    @State private var checkInNote: CheckInNote?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private enum Field { case note }
    @FocusState private var focus: Field?

    /// The picture currently shown in the hero (the selected season of the gallery, else the default art).
    private var shownPictureURL: URL? {
        let urls = BundledPlaceArt.variants(for: place, date: visit?.visitedAt)
        if urls.count > 1, urls.indices.contains(heroPage) { return urls[heroPage] }
        return BundledPlaceArt.url(for: place, date: visit?.visitedAt)
    }

    private func shareVisitedPlace() { showingPlaceShare = true }

    private var visit: Visit? { resolvedVisits(entities, catalog: catalog)[place.id] }
    private var tint: Color { Theme.color(for: place.kind) }

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                    SeasonalHero(place: place, visit: visit, page: $heroPage)
                        .frame(height: max(240, geo.size.width * 0.75) + geo.safeAreaInsets.top)
                        // Tapping the picture opens the zoomable viewer (the overlays after this are above it and keep their own taps).
                        .contentShape(Rectangle())
                        .onTapGesture { if shownPictureURL != nil { showingViewer = true } }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Opens the picture full screen")
                        .overlay(alignment: .bottom) { markMomentOverlay }
                        .overlay(alignment: .bottomLeading) { GenericPictureIndicator(place: place).padding(.leading, 6).padding(.bottom, 6) }
                    VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                        header
                        // The two action buttons stack at the action-button gap (10 pt), not at the 18 pt between blocks.
                        VStack(alignment: .leading, spacing: PlaceActionMetrics.spacing) {
                            primaryButton
                            // A checked-in visit is already verified: the button (and its result) only upgrades a plain visit.
                            if visit?.checkedInAt == nil { checkInButton }
                        }
                        if let visit { dateCard }
                        PlaceRatingCard(rows: ratingRows)
                        locationCard
                        // Order: Film locations, Travel story, About, Facts, Contact, then the visit Notes, then Sources.
                        let stories = storyLoader.index.stories(for: catalog.canonicalID(place.id))
                        PlaceDetailsSection(piece: .films, place: place, details: details, accent: tint,
                                            searchCountry: place.countryNames(in: catalog, home: home))
                        if !stories.isEmpty { StoryCard(stories: stories, placeID: catalog.canonicalID(place.id)) }
                        ForEach([PlaceDetailsSection.Piece.about, .facts], id: \.self) {
                            PlaceDetailsSection(piece: $0, place: place, details: details, accent: tint,
                                                searchCountry: place.countryNames(in: catalog, home: home))
                        }
                        PlaceDetailsSection(piece: .contact, place: place, details: details, accent: tint,
                                            searchCountry: place.countryNames(in: catalog, home: home))
                        if visit != nil { noteCard }
                        reportErrorSection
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
        // Any place can be shared (cards and postcards): round button at the top right, same size and style as the back button.
        .overlay(alignment: .topTrailing) {
            do {
                Button { shareVisitedPlace() } label: {
                    Group {
                        if preparingShare { ProgressView().tint(.white) }
                        else { Image(systemName: "square.and.arrow.up").font(.body.weight(.semibold)).foregroundStyle(.white) }
                    }
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.15), lineWidth: 0.5))
                    .environment(\.colorScheme, .dark)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(preparingShare)
                .accessibilityLabel("Share this place")
                .padding(12)
            }
        }
        .fullScreenCover(isPresented: $showingViewer) {
            if let url = shownPictureURL { PictureViewer(url: url, title: place.name) }
        }
        .sheet(isPresented: $showingPlaceShare) {
            PlaceShareScreen(place: place, visit: visit, catalog: catalog, home: home, details: details, initialPicture: heroPage)
        }
        // Shown by the root host, above the navigation bar buttons and the hero buttons.
        .hostedMilestoneBanners(moment)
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

    private var home: String { settings.homeCountry(in: catalog) }

    /// The place's known Roampass scores for the "Roampass rating" card (none: no card).
    private var ratingRows: [PlaceRatingRow] {
        PlaceRatingRows.make(for: place, homeCountry: home, groupName: { $0.title },
                             countryName: { catalog.profile(for: $0)?.name ?? $0 })
    }
    /// The country the header chips name: the one picked in the scope switcher when the place lists it. Display only.
    private var displayHome: String { settings.displayHome(for: place, in: catalog) }

    private var header: some View {
        let countries = place.countryNames(in: catalog, home: displayHome)
        return VStack(alignment: .leading, spacing: 10) {
            Text(place.name).font(Theme.rounded(.largeTitle, weight: .heavy)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: 8) {
                if let region = place.displayRegion(home: displayHome), region != countries { chip(region, color: Theme.ink) }
                chip((place.primaryCountry(home: displayHome).map(Flag.emoji) ?? "") + " " + countries, color: Theme.ink)
                chip(place.typeLabel, color: place.typeColor)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(([place.typeLabel] + [place.displayRegion(home: displayHome)].compactMap { $0 } + [countries]).joined(separator: ", "))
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
                            .font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(.white)
                            .padding(.horizontal, PlaceActionMetrics.horizontalPadding).frame(maxWidth: .infinity, alignment: .leading)
                        segmentDivider
                        Button { setConfirming(false); loaded = false; focus = nil; store.unmark(placeID: place.id) } label: {
                            Text("Yes").font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                        segmentDivider
                        Button { setConfirming(false) } label: {
                            Text("No").font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 64).frame(maxHeight: .infinity).contentShape(Rectangle())
                        }
                    }
                    .transition(.opacity)
                } else {
                    HStack(spacing: 8) {
                        HStack(spacing: 8) {
                            // Proof of presence: the same marker as on the cards, at the left of the bar content.
                            if visit.checkedInAt != nil { CheckedInMarker() }
                            Text(visit.visitedAt.map { "Visited on \($0.formatted(.dateTime.day().month(.abbreviated).year()))" } ?? "Visited")
                                .font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(.white)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel((visit.visitedAt.map { "Visited on \($0.formatted(date: .long, time: .omitted))" } ?? "Visited")
                                            + (visit.checkedInAt != nil ? ", checked in" : ""))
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
                    .padding(.leading, PlaceActionMetrics.horizontalPadding).padding(.trailing, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, minHeight: PlaceActionMetrics.minHeight)
            .background(confirmingUnvisit ? Theme.dangerFill : Theme.actionFill,  // visited = badge blue; muted red only while confirming
                        in: RoundedRectangle(cornerRadius: PlaceActionMetrics.cornerRadius, style: .continuous))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: confirmingUnvisit)
        } else {
            Button {
                moment.mark(place, visitedBefore: Set(resolvedVisits(entities, catalog: catalog).keys), catalog: catalog, home: home, store: store)
            } label: {
                Label("Mark as visited", systemImage: "checkmark.circle").placeAction(.primary)
            }
        }
    }

    /// Full-width button before the Sources: opens a mail the user edits and sends (no network request in the app).
    private var reportErrorSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Link(destination: ReportErrorMail.url(placeName: place.name, placeID: place.id)) {
                Label("Report a mistake", systemImage: "exclamationmark.bubble").lineLimit(1).minimumScaleFactor(0.85).placeAction(.secondary)
            }
            .accessibilityHint("Opens a mail you can edit before sending")
            Text("Tell us if the picture, the description or anything else about this place is wrong.")
                .font(.footnote).foregroundStyle(Theme.slate).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// One fix, then: at this place = check in (creates or confirms the visit); elsewhere = say how far, nothing blocked.
    private var checkInButton: some View {
        VStack(alignment: .leading, spacing: 10) {
            checkInControl
            if let note = checkInNote { checkInCard(note) }
        }
    }

    private func checkInCard(_ note: CheckInNote) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: note.icon).font(.body.weight(.semibold)).foregroundStyle(Theme.accent).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(note.title).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                if let detail = note.detail { Text(detail).font(.footnote).foregroundStyle(Theme.slate) }
                if note.opensSettings {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .font(Theme.rounded(.footnote, weight: .semibold)).frame(minHeight: 44, alignment: .leading)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { checkInNote = nil } label: {
                Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(Theme.slate)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("Dismiss message")
        }
        .padding(.leading, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.noticeRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: ScreenMetrics.noticeRadius, style: .continuous).strokeBorder(Theme.line, lineWidth: 0.5))
        .accessibilityElement(children: .contain)
    }

    private func show(_ note: CheckInNote) {
        checkInNote = note
        UIAccessibility.post(notification: .announcement, argument: [note.title, note.detail].compactMap { $0 }.joined(separator: ". "))
    }

    private var checkInControl: some View {
        Button { Task { await checkIn() } } label: {
            HStack(spacing: 8) {
                if checkInService.isLocating { ProgressView() } else { Image(systemName: "location") }
                Text(checkInService.isLocating ? "Finding you…" : "Check in here")
            }
            .placeAction(.secondary)
        }
        .disabled(checkInService.isLocating)
        .accessibilityHint("Uses your location once, on this device only")
    }

    private func checkIn() async {
        checkInNote = nil
        let result = await checkInService.locateAndMatch(catalog: catalog)
        switch result {
        case .failed(let failure):
            // Title and detail are two different sentences (never the full `failure.message` plus a repeat of its second half).
            let (title, detail): (String, String) = switch failure {
            case .denied: ("Location is off for Roampass", "Allow location in Settings.")
            case .unavailable: ("Your position is not available right now", "Try again in a moment.")
            case .timedOut: ("Could not find your position in time", "Try again with a clearer view of the sky.")
            }
            show(CheckInNote(icon: "location.slash", title: title, detail: detail, opensSettings: failure == .denied))
        case .found(let position, let matches):
            if matches.contains(where: { $0.place.id == place.id }) {
                moment.mark(place, visitedBefore: Set(resolvedVisits(entities, catalog: catalog).keys), catalog: catalog, home: home, store: store,
                            checkedIn: true, announceCheckIn: false)
                show(CheckInNote(icon: "location.fill", title: "Checked in at \(place.name)", detail: nil))
            } else {
                let matcher = await checkInService.matcher(catalog: catalog)
                let away = matcher.distance(from: position, to: place).map(checkInDistanceText) ?? "far"
                show(CheckInNote(icon: "location.slash", title: "You are not at \(place.name) yet.",
                                 detail: "The closest point is \(away) away."))
            }
        }
    }

    /// The pressed stamp over the bottom of the hero picture (milestone notices are a separate top overlay).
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

    private func card<Content: View>(_ title: String, bottomPadding: CGFloat = ScreenMetrics.cardPadding, @ViewBuilder _ content: () -> Content) -> some View {
        SectionCard(title: title, bottomPadding: bottomPadding) { content() }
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

/// An inline check-in result under the button; stays until dismissed.
struct CheckInNote: Equatable {
    let icon: String
    let title: String
    let detail: String?
    var opensSettings = false
}
