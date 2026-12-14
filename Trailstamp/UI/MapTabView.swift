import SwiftUI
import SwiftData
import MapKit
import CoreLocation

/// The Map tab: the whole catalog (or only visited places) on a muted Apple map, clustered by `Catalog.mapItems`.
/// MapKit loads its own tiles; the app makes no network requests. Location is requested only when the user taps the locate button.
struct MapTabView: View {
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Query private var entities: [VisitEntity]
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var scheme

    @State private var handle = MapHandle()
    @State private var initialRegion: MKCoordinateRegion?
    @State private var camera: CameraRequest?
    @State private var bottomInset: CGFloat = 0
    @State private var stackedIDs: [String]?
    @State private var selectedID: String?
    @State private var showingList = false
    @State private var started = false
    @State private var moment = MarkMoment()
    @State private var locator = LocationHelper()
    @State private var showingLocationOff = false
    @Namespace private var mapScope
    @Environment(\.openURL) private var openURL

    var body: some View {
        let visits = resolvedVisits(entities)
        let visitedIDs = Set(visits.keys)
        NavigationStack {
            mapView(visits: visits, visitedIDs: visitedIDs)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        .onAppear { start(visitedIDs) }
        .overlay(alignment: .top) { MilestoneBanners(moment: moment) }
        .onChange(of: selectedID) { _, _ in moment.endStamp() }
        .onDisappear { moment.cancel() }
        .simultaneousGesture(TapGesture().onEnded { moment.dismissBanners() })
    }

    private func mapView(visits: [String: Visit], visitedIDs: Set<String>) -> some View {
        Color.clear
            .background {
                PlaceMapView(catalog: catalog, visitedIDs: visitedIDs, selectedID: $selectedID, handle: handle,
                             initialRegion: initialRegion, camera: camera, showsUser: locator.isAuthorized,
                             bottomInset: bottomInset, reduceMotion: reduceMotion) { ids in
                    stackedIDs = ids; showingList = true
                }
                .ignoresSafeArea()
            }
            .overlay(alignment: .topTrailing) {
                VStack(spacing: 12) {
                    SettingsButton(onMap: true)
                    CircleIconButton(systemImage: locator.isAuthorized ? "location.fill" : "location", label: "Show my location", onMap: true) {
                        locate()
                    }
                    MapCompassButton(handle: handle)
                }
                .padding(12)
            }
            .alert("Location is off", isPresented: $showingLocationOff) {
                Button("Open Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Location is off for Trailstamp. You can turn it on in Settings.") }
            .onChange(of: locator.fixCount) { _, _ in
                // One-shot fix after tapping the locate button: centre the camera (about 25 km) and drop the fix.
                guard let coordinate = locator.fix else { return }
                camera = CameraRequest(region: MKCoordinateRegion(center: coordinate, latitudinalMeters: 25_000, longitudinalMeters: 25_000))
                locator.fix = nil
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Map of places")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    HStack { legend; Spacer() }
                    if voiceOver {
                        Button { stackedIDs = nil; showingList = true } label: { Label("Places list", systemImage: "list.bullet") }
                            .buttonStyle(.bordered).tint(MapPalette.visited)
                    }
                    if let id = selectedID, let place = catalog.place(id: id) {
                        card(place, visit: visits[id])
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 8)
                .background(GeometryReader { Color.clear.preference(key: InsetKey.self, value: $0.size.height) })
            }
            .onPreferenceChange(InsetKey.self) { bottomInset = $0 }
            .sheet(isPresented: $showingList, onDismiss: { stackedIDs = nil }) { listSheet(visits: visits, visitedIDs: visitedIDs) }
    }

    /// Decorative legend; VoiceOver users get the same information from each marker's label.
    private var legend: some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) { Circle().fill(MapPalette.visited).frame(width: 12, height: 12).overlay(Circle().strokeBorder(.white, lineWidth: 1.5)); Text("Visited") }
            HStack(spacing: 5) { Circle().fill(Theme.slate).frame(width: 8, height: 8); Text("Not visited") }
        }
        .font(.caption.weight(.medium)).dynamicTypeSize(...DynamicTypeSize.xLarge).foregroundStyle(Theme.ink)
        .padding(.horizontal, 12).padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Legend: visited places are blue, others are grey")
        .accessibilityHidden(true)
    }

    private func card(_ place: Place, visit: Visit?) -> some View {
        let navy = Color(red: 0.04, green: 0.06, blue: 0.10)
        let justMarked = moment.stampedPlaceID == place.id && visit != nil
        return HStack(alignment: .bottom, spacing: 10) {
            NavigationLink(value: place) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Circle().fill(place.typeColor).frame(width: 7, height: 7)
                        Text(place.typeLabel.uppercased())
                            .font(.caption2.weight(.bold)).tracking(0.8).foregroundStyle(.white.opacity(0.9))
                            .lineLimit(1)
                    }
                    Text(place.name).font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(.white)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : (justMarked ? 3 : 2)).multilineTextAlignment(.leading)
                    Text(subtitle(place, visit))
                        .font(.footnote).foregroundStyle(.white.opacity(0.82))
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2).multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(visit.map { v in
                "\(place.name), " + (v.visitedAt.map { "Visited on \($0.formatted(date: .long, time: .omitted))" } ?? "Visited, date unknown")
            } ?? place.name)
            .accessibilityHint("Opens the place page")
        }
        .environment(\.colorScheme, .dark)  // text sits on the art's dark gradient in both appearances
        .padding(.trailing, justMarked ? 80 : 0)  // keep text clear of the fresh stamp
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .bottomLeading)
        .background {
            ZStack {
                PlaceArtwork(place: place, visit: nil, style: .card)
                LinearGradient(stops: [.init(color: .clear, location: 0.0),
                                       .init(color: navy.opacity(0.6), location: 0.3),
                                       .init(color: navy.opacity(0.88), location: 0.55),
                                       .init(color: navy.opacity(0.92), location: 1)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .overlay {
            ZStack(alignment: .bottomTrailing) {
                if justMarked, let visit {
                    MarkedStamp(place: place, visit: visit, catalog: catalog, size: 84)
                        .padding(.trailing, 10).padding(.bottom, 6)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .overlay(alignment: .topTrailing) {
            if !justMarked {
                VisitChip(placeName: place.name, visited: visit != nil, onMark: {
                    moment.mark(place, visitedBefore: Set(resolvedVisits(entities).keys), catalog: catalog, store: store)
                }, onRemove: {
                    store.unmark(placeID: place.id)
                    moment.unmarked()
                })
                .id(place.id)
            }
        }
        .animation(.easeOut(duration: 0.25), value: moment.stampedPlaceID)
        .onChange(of: visit == nil) { _, gone in if gone { moment.unmarked() } }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
    }

    private func subtitle(_ place: Place, _ visit: Visit?) -> String {
        let location = place.locationLine(in: catalog)
        guard let visit else { return location }
        let when = visit.visitedAt.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "date unknown"
        return "\(location)\nVisited \u{00B7} \(when)"
    }

    private func listSheet(visits: [String: Visit], visitedIDs: Set<String>) -> some View {
        // Visited places first, then other places currently on screen (max 50 in total).
        let onScreen = handle.visiblePlaceIDs(limit: 50).filter { !visitedIDs.contains($0) }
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
        initialRegion = Self.fitRegion(catalog.mapExtent(of: Array(visitedIDs)))
    }

    private func locate() {
        switch locator.status {
        case .denied, .restricted: showingLocationOff = true
        default: locator.requestFix()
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

private struct InsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Location for the locate button only: one-shot fixes, never stored or sent anywhere.
@Observable
final class LocationHelper: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private(set) var status: CLAuthorizationStatus
    var fix: CLLocationCoordinate2D?
    private(set) var fixCount = 0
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

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        if wantsFix, isAuthorized { manager.requestLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard wantsFix, let last = locations.last else { return }
        wantsFix = false
        fix = last.coordinate
        fixCount += 1
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { wantsFix = false }
}
