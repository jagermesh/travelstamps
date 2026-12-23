import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// The Map tab: catalog places on a muted Apple map (`MKMapView`) with tiered annotation sets and native clustering;
/// visited places are always shown.
/// MapKit loads its own tiles; the app makes no network requests. Location is requested only when the user taps the locate button.
struct MapTabView: View {
    let catalog: Catalog
    /// The Explore category filter (union); empty shows every place.
    var groups: Set<PlaceGroup> = []
    /// True while a place page is pushed on the map's own stack; the parent hides its header buttons and chips then.
    @Binding var detailShown: Bool
    @Environment(VisitStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var scheme

    @State private var path = NavigationPath()
    @State private var model = MapScreenModel()
    @State private var initialRegion: MKCoordinateRegion?
    @State private var camera: CameraRequest?
    @State private var bottomInset: CGFloat = 0
    @State private var stackedIDs: [String]?
    @State private var selectedID: String?
    @State private var showingList = false
    @State private var started = false
    /// The region last fitted to the scope's places; a refit happens only while the camera is still there.
    @State private var lastFit: MKCoordinateRegion?
    @State private var moment = MarkMoment()
    @State private var showingLocationOff = false
    @Namespace private var mapScope
    /// Extra lift of the legend above the block's 8 pt bottom padding: about a 20 pt gap above the tab bar.
    private static let legendLift: CGFloat = 12
    @Environment(\.openURL) private var openURL

    var body: some View {
        let visits = resolvedVisits(entities, catalog: catalog)
        let visitedIDs = Set(visits.keys)
        NavigationStack(path: $path) {
            mapView(visits: visits, visitedIDs: visitedIDs)
                // Keeps the corner controls (locate, compass) below the Explore header buttons floating over the map.
                .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: ScreenTitle.topPadding + 44 + ScreenTitle.bottomPadding + ScreenTitle.contentTop + 44 + 4) }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        // The left end of Explore's header button row (the right end holds check-in, map toggle and settings). Applied after
        // the top inset so it sits in that row, at the same offsets as those buttons.
        .overlay(alignment: .topLeading) {
            CircleIconButton(systemImage: model.locator.isAuthorized ? "location.fill" : "location", label: "Show my location", onMap: true) {
                locate()
            }
            .padding(.leading, ScreenTitle.horizontalPadding).padding(.top, ScreenTitle.topPadding)
            // These overlays live outside the stack, so they are removed while a place page is on top.
            .opacity(path.isEmpty ? 1 : 0).allowsHitTesting(path.isEmpty).accessibilityHidden(!path.isEmpty)
        }
        .onChange(of: path.count) { _, count in detailShown = count > 0 }
        .onAppear { start(visitedIDs) }
        .task(id: FitKey(scope: settings.scopeTarget(in: catalog).scope, home: settings.scopeTarget(in: catalog).home, interests: settings.interests, hiddenBase: settings.hiddenBase)) { await fitScope() }
        .hostedMilestoneBanners(moment)
        .onChange(of: selectedID) { _, _ in moment.endStamp() }
        .onDisappear { moment.cancel() }
        .simultaneousGesture(TapGesture().onEnded { moment.dismissBanners() })
    }

    private func mapView(visits: [String: Visit], visitedIDs: Set<String>) -> some View {
        Color.clear
            .background {
                PlaceMapView(catalog: catalog, visitedIDs: visitedIDs, interests: settings.interests, hiddenBase: settings.hiddenBase, groups: groups, selectedID: $selectedID, handle: model.handle,
                             initialRegion: initialRegion, camera: camera, showsUser: model.locator.isAuthorized,
                             bottomInset: bottomInset, reduceMotion: reduceMotion) { ids in
                    stackedIDs = ids; showingList = true
                }
                .ignoresSafeArea()
            }
            .overlay(alignment: .topTrailing) {
                // Below the header buttons and the chip row.
                HStack(alignment: .top) {
                    Spacer()
                    MapCompassButton(handle: model.handle)
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4)
            }
            .alert("Location is off", isPresented: $showingLocationOff) {
                Button("Open Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Location is off for Roampass. You can turn it on in Settings.") }
            .onChange(of: model.locator.failed) { _, failed in
                if failed { model.locator.failed = false; showingLocationOff = true }
            }
            .onChange(of: model.locator.fixCount) { _, _ in
                // One-shot fix after tapping the locate button: centre the camera (about 25 km) and drop the fix.
                guard let coordinate = model.locator.fix else { return }
                camera = CameraRequest(region: MKCoordinateRegion(center: coordinate, latitudinalMeters: 25_000, longitudinalMeters: 25_000))
                model.locator.fix = nil
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Map of places")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    // Centred above the tab bar; hidden while a place card is showing.
                    if selectedID == nil {
                        HStack { Spacer(); legend; Spacer() }.padding(.bottom, Self.legendLift).transition(.opacity)
                    }
                    if voiceOver {
                        Button { stackedIDs = nil; showingList = true } label: { Label("List of places", systemImage: "list.bullet") }
                            .buttonStyle(.bordered).tint(Theme.mapVisited)
                    }
                    if let id = selectedID, let place = catalog.place(id: id) {
                        card(place, visit: visits[id])
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: selectedID)
                .padding(.horizontal, 16).padding(.bottom, 8)
                .background(GeometryReader { Color.clear.preference(key: InsetKey.self, value: $0.size.height) })
            }
            .onPreferenceChange(InsetKey.self) { bottomInset = $0 }
            .sheet(isPresented: $showingList, onDismiss: { stackedIDs = nil }) { listSheet(visits: visits, visitedIDs: visitedIDs) }
    }

    /// A legend swatch: the real map marker bitmap (same cache as the map), scaled to fit the capsule.
    private func legendMarker(_ image: UIImage) -> some View {
        Image(uiImage: image).resizable().scaledToFit().frame(width: 24, height: 24)
    }

    /// Decorative legend; VoiceOver users get the same information from each marker's label.
    private var legend: some View {
        HStack(spacing: 12) {
            HStack(spacing: 3) { legendMarker(MarkerImages.pin(visited: true, selected: false, scheme: scheme)); Text("Visited") }
            HStack(spacing: 3) { legendMarker(MarkerImages.category(group: .mountains, selected: false, scheme: scheme)); Text("Not visited yet") }
        }
        .font(.caption.weight(.medium)).dynamicTypeSize(...DynamicTypeSize.xLarge).foregroundStyle(Theme.ink)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Legend: visited places have a blue check marker, others show a category icon")
        .accessibilityHidden(true)
    }

    private func card(_ place: Place, visit: Visit?) -> some View {
        let justMarked = moment.stampedPlaceID == place.id && visit != nil
        return PlaceMapCard(place: place, visit: visit, catalog: catalog, home: settings.displayHome(for: place, in: catalog),
                            stamped: justMarked, onMark: {
            moment.mark(place, visitedBefore: Set(resolvedVisits(entities, catalog: catalog).keys), catalog: catalog, home: settings.homeCountry(in: catalog), store: store)
        }, onRemove: {
            store.unmark(placeID: place.id)
            moment.unmarked()
        })
        .animation(.easeOut(duration: 0.25), value: moment.stampedPlaceID)
        .onChange(of: visit == nil) { _, gone in if gone { moment.unmarked() } }
    }

    private func listSheet(visits: [String: Visit], visitedIDs: Set<String>) -> some View {
        // Visited places first, then other places currently on screen (max 50 in total).
        let onScreen = model.handle.visiblePlaceIDs(limit: 50).filter { !visitedIDs.contains($0) }
        let ids: [String] = stackedIDs ?? Array((visitedIDs.sorted() + onScreen).prefix(50))
        let places = ids.compactMap { catalog.place(id: $0) }
        return NavigationStack {
            ScrollView {
                PlaceList(places: places, visits: visits, catalog: catalog).padding(16)
            }
            .background(Theme.canvas)
            .navigationTitle("Places on the map").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showingList = false } } }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
    }

    // MARK: camera

    private func start(_ visitedIDs: Set<String>) {
        guard !started else { return }
        started = true
    }

    private struct FitKey: Hashable { let scope: Scope; let home: String; let interests: Set<Interest>; let hiddenBase: Set<PlaceGroup> }

    /// Fits the camera to the places of the current scope: as the initial region, and again when the scope (or Home)
    /// changes, unless the user has already moved the map away from the last fit.
    private func fitScope() async {
        let target = settings.scopeTarget(in: catalog)
        let (scope, home, interests, hiddenBase, catalog) = (target.scope, target.home, settings.interests, settings.hiddenBase, catalog)
        let box = await Task.detached(priority: .userInitiated) { () -> MapBounds? in
            guard scope == .home else { return nil }
            let ids = catalog.places(in: .home, homeCountry: home, kind: nil, query: "", featuredOnly: true, interests: interests,
                                       hiddenBase: hiddenBase).map(\.id)
            return catalog.mapExtent(of: ids)
        }.value
        if Task.isCancelled { return }
        let region = Self.fitRegion(box)
        if initialRegion == nil {
            initialRegion = region
        } else if !userMovedCamera() {
            camera = CameraRequest(region: region)
        }
        lastFit = region
    }

    private func userMovedCamera() -> Bool {
        guard let fit = lastFit else { return false }
        let now = model.handle.mapView.region
        return abs(now.center.latitude - fit.center.latitude) > fit.span.latitudeDelta * 0.1
            || abs(now.center.longitude - fit.center.longitude) > fit.span.longitudeDelta * 0.1
            || now.span.latitudeDelta > fit.span.latitudeDelta * 1.3 || now.span.latitudeDelta < fit.span.latitudeDelta * 0.7
    }

    private func locate() {
        switch model.locator.status {
        case .denied, .restricted: showingLocationOff = true
        default: model.locator.requestFix()
        }
    }

    /// World view when there is no extent; about 200 km around a single point; else padded box.
    static func fitRegion(_ box: MapBounds?) -> MKCoordinateRegion {
        guard let b = box else {
            return MKCoordinateRegion(center: .init(latitude: 25, longitude: 0), span: .init(latitudeDelta: 120, longitudeDelta: 300))
        }
        let center = CLLocationCoordinate2D(latitude: (b.minLatitude + b.maxLatitude) / 2,
                                            longitude: (b.minLongitude + b.maxLongitude) / 2)
        let latSpan = (b.maxLatitude - b.minLatitude) * 1.5, lonSpan = (b.maxLongitude - b.minLongitude) * 1.5
        if latSpan < 0.01 && lonSpan < 0.01 {
            return MKCoordinateRegion(center: center, latitudinalMeters: 200_000, longitudinalMeters: 200_000)
        }
        return MKCoordinateRegion(center: center, span: .init(latitudeDelta: min(150, max(0.5, latSpan)),
                                                              longitudeDelta: min(350, max(0.5, lonSpan))))
    }
}

/// Owns the heavy map objects. SwiftUI may rebuild the view struct (and this holder) many times and keeps only the first
/// `@State` value; `lazy` makes the real `MKMapView` and `CLLocationManager` once, when first used.
@MainActor
final class MapScreenModel {
    lazy var handle = MapHandle()
    lazy var locator = LocationHelper()
}

private struct InsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Location for the locate button only: one-shot fixes, never stored or sent anywhere.
@MainActor @Observable
final class LocationHelper: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus
    var fix: CLLocationCoordinate2D?
    private(set) var fixCount = 0
    /// Set when the fix failed; the Map tab shows the "Location is off" alert for it.
    var failed = false
    private var wantsFix = false

    var isAuthorized: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    override init() {
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestFix() {
        wantsFix = true
        if status == .notDetermined { manager.requestWhenInUseAuthorization() }
        else if isAuthorized { manager.requestLocation() }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let new = manager.authorizationStatus
        Task { @MainActor in
            self.status = new
            // A pending request belongs to the tap that started it: drop it on denial, and never act on a later
            // authorization change (for example turning location on in Settings days later).
            if new == .denied || new == .restricted { self.wantsFix = false }
            else if self.wantsFix, self.isAuthorized { self.manager.requestLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        Task { @MainActor in
            guard self.wantsFix else { return }
            self.wantsFix = false
            self.fix = last.coordinate
            self.fixCount += 1
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            guard self.wantsFix else { return }
            self.wantsFix = false
            self.failed = true
        }
    }
}
