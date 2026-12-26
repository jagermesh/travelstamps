import SwiftUI
import MapKit
import UIKit

// MARK: handle, camera request

/// Owns the `MKMapView` so SwiftUI siblings (the compass button, the list sheet) can reach it.
@MainActor
final class MapHandle {
    /// Created on first use, so a discarded `MapHandle()` costs nothing.
    lazy var mapView = MKMapView()

    /// Ids of the places currently on screen (singles only), at most `limit`.
    func visiblePlaceIDs(limit: Int) -> [String] {
        let shown = mapView.annotations(in: mapView.visibleMapRect).compactMap { ($0 as? PlaceAnnotation)?.placeID }
        return Array(shown.sorted().prefix(limit))
    }
}

struct CameraRequest: Equatable {
    let id = UUID()
    let region: MKCoordinateRegion
    static func == (a: CameraRequest, b: CameraRequest) -> Bool { a.id == b.id }
}

// MARK: annotations

final class PlaceAnnotation: NSObject, MKAnnotation {
    let placeID: String
    let name: String
    let coordinate: CLLocationCoordinate2D
    var isVisited: Bool
    /// The category glyph of the unvisited marker; nil without one (the plain pin). Set by the coordinator: the chosen category chip
    /// when there is one, else the first of the place's stored categories in `Category` order.
    var markerGroup: Category?

    init(place: Place, visited: Bool, markerGroup: Category?) {
        self.markerGroup = markerGroup
        placeID = place.id
        name = place.name
        coordinate = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        isVisited = visited
    }
}

// MARK: cached marker bitmaps

/// Markers are drawn once into cached bitmaps; annotation views only set `image`.
@MainActor
enum MarkerImages {
    private static var cache: [String: UIImage] = [:]

    static func pin(visited: Bool, selected: Bool, scheme: ColorScheme) -> UIImage {
        image(key: "pin-\(visited)-\(selected)-\(scheme == .dark)", scheme: scheme) {
            Group {
                if visited {
                    // Bright blue disc, thick white ring, dark outer ring and a check: unmistakable on dark and light maps.
                    let d: CGFloat = selected ? 28 : 22
                    Circle().fill(Theme.mapVisited)
                        .frame(width: d, height: d)
                        .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                        .overlay(Image(systemName: "checkmark").font(.system(size: d * 0.45, weight: .heavy)).foregroundStyle(.white))
                        .padding(1.5)
                        .background(Circle().fill(.black.opacity(0.35)))
                } else if selected {
                    Circle().fill(Theme.slate).frame(width: 14, height: 14)
                        .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2))
                } else {
                    Circle().fill(Theme.slate).frame(width: 8, height: 8)  // small muted dot, no ring
                }
            }
            .padding(6)
        }
    }

    /// The unvisited category marker (`MapMarkerArt`), at most about 17 groups x selected x scheme bitmaps, each drawn once.
    static func category(group: Category, selected: Bool, scheme: ColorScheme) -> UIImage {
        let key = "cat-\(group.rawValue)-\(selected)-\(scheme == .dark)"
        if let hit = cache[key] { return hit }
        let result = MapMarkerArt.image(symbol: group.symbol, visited: false, selected: selected, scheme: scheme, tint: Theme.color(for: group))
        // A failed render (an empty image) is never cached, so the next display draws the marker again.
        if result.size != .zero { cache[key] = result }
        return result
    }

    static func bubble(text: String, visited: Bool, scheme: ColorScheme) -> UIImage {
        image(key: "bubble-\(text)-\(visited)-\(scheme == .dark)", scheme: scheme) {
            Text(text)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.canvas)
                .padding(.horizontal, 6)
                .frame(minWidth: 38, minHeight: 38)
                .background(Theme.slate.opacity(0.95), in: Circle())
                .overlay(Circle().strokeBorder(visited ? Theme.mapVisited : .white.opacity(0.5), lineWidth: visited ? 3.5 : 1.5))
                .overlay(alignment: .topTrailing) {
                    if visited {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 14))
                            .foregroundStyle(Theme.mapVisited, .white)
                            .offset(x: 4, y: -4)
                    }
                }
                .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                .padding(8)
        }
    }

    private static func image<V: View>(key: String, scheme: ColorScheme, @ViewBuilder _ content: () -> V) -> UIImage {
        if let hit = cache[key] { return hit }
        let renderer = ImageRenderer(content: content().environment(\.colorScheme, scheme))
        renderer.scale = UIScreen.main.scale
        let result = renderer.uiImage ?? UIImage()
        if result.size != .zero { cache[key] = result }  // an empty render is not remembered
        return result
    }
}

// MARK: annotation views

private func schemeOf(_ view: UIView) -> ColorScheme { view.traitCollection.userInterfaceStyle == .dark ? .dark : .light }

/// Unvisited marker: joins clusters. MapKit requires `clusteringIdentifier` to be fixed before a view is added and never
/// changed, so visited places use their own class and reuse identifier instead of toggling it.
class PlaceAnnotationView: MKAnnotationView {
    static let reuseID = "place"
    static let clusterID = "place"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        collisionMode = .circle
        canShowCallout = false
        isAccessibilityElement = true
        accessibilityTraits = .button
        configure()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: PlaceAnnotationView, _) in self.refresh() }
    }
    required init?(coder: NSCoder) { fatalError() }

    /// The clustering identifier, priority and collision mode. Set in `init` AND again before every display and on every dequeue:
    /// a view that comes back from the reuse queue (after annotations were removed, e.g. by a category chip) must still cluster.
    /// The values never differ between calls, so the "never changed" rule of MapKit holds.
    /// Every assignment is guarded: MapKit re-runs its annotation layout on each set, even of an equal value, which would loop.
    func configure() {
        if clusteringIdentifier != Self.clusterID { clusteringIdentifier = Self.clusterID }
        if displayPriority != .defaultLow { displayPriority = .defaultLow }
        if collisionMode != .circle { collisionMode = .circle }
    }

    override var annotation: MKAnnotation? { didSet { refresh() } }
    override func prepareForDisplay() { super.prepareForDisplay(); refresh() }
    override func setSelected(_ selected: Bool, animated: Bool) { super.setSelected(selected, animated: animated); refresh() }

    /// Generous touch target around the small marker image.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: min(0, (bounds.width - 44) / 2), dy: min(0, (bounds.height - 44) / 2)).contains(point)
    }

    /// Image and labels only; never the clustering identifier.
    @MainActor func refresh() {
        guard let place = annotation as? PlaceAnnotation else { return }
        let new: UIImage
        if !place.isVisited, let group = place.markerGroup {
            new = MarkerImages.category(group: group, selected: isSelected, scheme: schemeOf(self))
        } else {
            new = MarkerImages.pin(visited: place.isVisited, selected: isSelected, scheme: schemeOf(self))
        }
        if image !== new { image = new }  // the bitmaps are cached: an unchanged marker must not touch MapKit's layout
        accessibilityLabel = place.name + (place.isVisited ? ", visited" : ", not visited")
    }
}

/// Visited marker: never clustered, always shown.
final class VisitedPinView: PlaceAnnotationView {
    static let visitedReuseID = "visited"

    override func configure() {
        if clusteringIdentifier != nil { clusteringIdentifier = nil }
        if displayPriority != .required { displayPriority = .required }
        if collisionMode != .circle { collisionMode = .circle }
    }
}

final class PlaceClusterView: MKAnnotationView {
    static let weakTable = NSHashTable<PlaceClusterView>.weakObjects()
    private var lastSignature = -1

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        collisionMode = .circle
        displayPriority = .defaultHigh
        canShowCallout = false
        isAccessibilityElement = true
        accessibilityTraits = .button
        Self.weakTable.add(self)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: PlaceClusterView, _) in self.refresh() }
    }
    required init?(coder: NSCoder) { fatalError() }

    override var annotation: MKAnnotation? { didSet { refresh() } }
    override func prepareForDisplay() { super.prepareForDisplay(); refresh() }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: min(0, (bounds.width - 44) / 2), dy: min(0, (bounds.height - 44) / 2)).contains(point)
    }

    @MainActor func refresh() {
        guard let cluster = annotation as? MKClusterAnnotation else { return }
        let members = cluster.memberAnnotations
        let visited = members.contains { ($0 as? PlaceAnnotation)?.isVisited == true }
        let count = members.count
        // Only redraw when the bubble changes (same count and visited flag: nothing to do).
        let signature = count * 2 + (visited ? 1 : 0)
        guard signature != lastSignature || image == nil else { return }
        lastSignature = signature
        image = MarkerImages.bubble(text: count > 999 ? "999+" : "\(count)", visited: visited, scheme: schemeOf(self))
        accessibilityLabel = "\(count) places" + (visited ? ", some visited" : "")
        accessibilityHint = "Zooms in"
    }
}

/// Set from a task cancellation handler, read by the background query.
final class StopFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var stopped = false
    func stop() { lock.lock(); stopped = true; lock.unlock() }
    var isStopped: Bool { lock.lock(); defer { lock.unlock() }; return stopped }
}

// MARK: representable

struct PlaceMapView: UIViewRepresentable {
    let catalog: Catalog
    let visitedIDs: Set<String>
    /// The categories turned on in Settings: the map shows the rated places of the visible rectangle that belong to one of them, plus the visited ones.
    var enabled: Set<Category> = []
    /// The category chosen with the Explore chips: only its places (visited ones styled as visited) are on the map.
    var groups: Set<Category> = []
    /// The Home / Global scope and the home country; `Catalog.mapPlaces` applies them (a visited place ignores the scope).
    var scope: Scope = .global
    var homeCountry: String = ""
    @Binding var selectedID: String?
    let handle: MapHandle
    let initialRegion: MKCoordinateRegion?
    let camera: CameraRequest?
    let showsUser: Bool
    let bottomInset: CGFloat
    let reduceMotion: Bool
    /// A cluster whose members share one spot cannot be split by zooming; the caller shows them as a list.
    let onStackedCluster: ([String]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MKMapView {
        let map = handle.mapView
        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        config.pointOfInterestFilter = .excludingAll
        map.preferredConfiguration = config
        map.showsCompass = false  // a compass button sits with the other controls
        map.showsScale = true
        map.isPitchEnabled = false
        map.register(PlaceAnnotationView.self, forAnnotationViewWithReuseIdentifier: PlaceAnnotationView.reuseID)
        map.register(VisitedPinView.self, forAnnotationViewWithReuseIdentifier: VisitedPinView.visitedReuseID)
        map.register(PlaceClusterView.self, forAnnotationViewWithReuseIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier)
        // The handle's map outlives this representable: a re-made view starts from a clean annotation set.
        map.removeAnnotations(map.annotations)
        map.delegate = context.coordinator
        return map
    }

    static func dismantleUIView(_ map: MKMapView, coordinator: Coordinator) {
        // A newer representable may already own the map: only the current delegate may tear it down.
        guard map.delegate === coordinator else { return }
        map.removeAnnotations(map.annotations)
        map.delegate = nil
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.parent = self
        c.apply(map)
    }

    @MainActor
    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: PlaceMapView
        private var byID: [String: PlaceAnnotation] = [:]
        private var visited: Set<String> = []
        private var loaded = false
        private var appliedInitial = false
        private var appliedEnabled: Set<Category> = []
        private var appliedGroups: Set<Category> = []
        private var appliedScope: Scope = .global
        private var appliedHome = ""
        private var lastCamera: UUID?
        private var syncingSelection = false

        init(_ parent: PlaceMapView) { self.parent = parent }

        /// The glyph of an unvisited marker: with a category chip chosen, that category (the first chosen group the place belongs to,
        /// whatever its other categories are); without one, the first of its stored categories, else the kind-derived one; nil = the plain pin.
        private func markerGroup(for p: Place) -> Category? {
            let chosen = parent.groups
            if !chosen.isEmpty {
                let mine = p.categories(in: parent.enabled)
                return Category.allCases.first { chosen.contains($0) && mine.contains($0) }
            }
            // Without a stored category the place still shows its kind-derived one (national park, landmark, ...), so a plain dot only
            // remains for places that belong to no category at all (a city or an airport without a stored category).
            return p.interests.first ?? p.kindCategory
        }

        /// The most places the map shows from the visible rectangle (visited places come on top and do not count).
        static let rectLimit = Catalog.mapDefaultLimit
        /// How long the camera must rest before the visible rectangle is queried again.
        private static let debounce = Duration.milliseconds(350)

        /// A visited place is on the map whatever its rating and scope: it only needs an enabled category (with a chip chosen, the chip)
        /// and not to be retired.
        private func visitedBelongs(_ p: Place) -> Bool {
            guard !p.retired, p.isShown(in: parent.enabled) else { return false }
            let chosen = parent.groups
            return chosen.isEmpty || !chosen.isDisjoint(with: p.categories(in: parent.enabled))
        }

        /// The map's visible region as a `MapRect` (longitude wraps through +-180; a span of 360 or more is the whole world).
        /// nil while the map has no valid camera yet (not laid out: empty bounds, or a non-finite / empty region).
        private static func mapRect(of map: MKMapView) -> MapRect? {
            let r = map.region
            guard !map.bounds.isEmpty, r.center.latitude.isFinite, r.center.longitude.isFinite,
                  r.span.latitudeDelta.isFinite, r.span.longitudeDelta.isFinite,
                  r.span.latitudeDelta > 0, r.span.longitudeDelta > 0 else { return nil }
            let lat = (min(90, max(-90, r.center.latitude - r.span.latitudeDelta / 2)), min(90, max(-90, r.center.latitude + r.span.latitudeDelta / 2)))
            guard r.span.longitudeDelta < 360 else { return MapRect(minLat: lat.0, maxLat: lat.1, minLon: -180, maxLon: 180) }
            func wrap(_ lon: Double) -> Double {
                let w = (lon + 180).truncatingRemainder(dividingBy: 360)
                return (w < 0 ? w + 360 : w) - 180
            }
            let half = r.span.longitudeDelta / 2
            return MapRect(minLat: lat.0, maxLat: lat.1, minLon: wrap(r.center.longitude - half), maxLon: wrap(r.center.longitude + half))
        }

        private func makeAnnotation(_ p: Place, visited: Bool) -> PlaceAnnotation {
            PlaceAnnotation(place: p, visited: visited, markerGroup: markerGroup(for: p))
        }

        func apply(_ map: MKMapView) {
            if let region = parent.initialRegion, !appliedInitial {
                appliedInitial = true
                map.setRegion(map.regionThatFits(region), animated: false)
            }
            if loaded && (parent.enabled != appliedEnabled || parent.groups != appliedGroups
                          || parent.scope != appliedScope || parent.homeCountry != appliedHome) {
                // The set of shown places changed (an interest or a category chip): bring the annotation set in line by a
                // diff. Removing every annotation and adding them again in one pass leaves MapKit's clustering stuck off.
                rebuild(map)
            }
            if !loaded {
                loaded = true
                appliedEnabled = parent.enabled
                appliedGroups = parent.groups
                appliedScope = parent.scope; appliedHome = parent.homeCountry
                visited = parent.visitedIDs
                load(map)
            } else if parent.visitedIDs != visited {
                updateVisited(map, new: parent.visitedIDs)
            }
            if map.showsUserLocation != parent.showsUser { map.showsUserLocation = parent.showsUser }
            updateMargins(map)
            if let cam = parent.camera, cam.id != lastCamera {
                lastCamera = cam.id
                map.setRegion(map.regionThatFits(cam.region), animated: !parent.reduceMotion)
            }
            syncSelection(map)
        }

        // MARK: visible rectangle

        /// Ids of the last `Catalog.mapPlaces` answer (best rated first); the places themselves live in `byID`.
        private var rectIDs: [String] = []
        /// Ids whose annotation is on the map right now.
        private var present: Set<String> = []
        private var refreshTask: Task<Void, Never>?
        private var refreshVersion = 0

        /// Queries the places of the visible rectangle after `delay` (the camera must stay put), off the main thread. A newer request
        /// replaces this one (version token); the answer then goes through the annotation diff in `syncAnnotations`.
        private func requestRefresh(_ map: MKMapView, after delay: Duration, attempt: Int = 0) {
            refreshTask?.cancel()
            refreshVersion += 1
            let version = refreshVersion
            refreshTask = Task { @MainActor [weak self, weak map] in
                if delay > .zero { try? await Task.sleep(for: delay) }
                guard !Task.isCancelled, let self, let map, version == self.refreshVersion, attempt < 40 else { return }
                guard let rect = Self.mapRect(of: map) else {
                    // Not laid out yet: ask again shortly (a camera event may also come first and replace this request).
                    self.requestRefresh(map, after: .milliseconds(200), attempt: attempt + 1)
                    return
                }
                let (catalog, scope, home) = (self.parent.catalog, self.parent.scope, self.parent.homeCountry)
                let (enabled, chips, visited) = (self.parent.enabled, self.parent.groups, self.visited)
                let limit = Self.rectLimit
                let stop = StopFlag()
                let places = await withTaskCancellationHandler {
                    await Task.detached(priority: .userInitiated) { () -> [Place] in
                        func query(_ chip: Category?) -> [Place] {
                            catalog.mapPlaces(in: rect, scope: scope, homeCountry: home, enabled: enabled, selected: chip,
                                              limit: limit, visitedIDs: visited, isCancelled: { stop.isStopped })
                        }
                        guard !chips.isEmpty else { return query(nil) }
                        var seen = Set<String>()
                        return Category.allCases.filter { chips.contains($0) }.flatMap { query($0) }.filter { seen.insert($0.id).inserted }
                    }.value
                } onCancel: { stop.stop() }
                guard !Task.isCancelled, version == self.refreshVersion else { return }
                self.install(places, in: map)
            }
        }

        /// Takes the answer: annotations are made only for the places not seen before, the rest is the diff of `syncAnnotations`.
        private func install(_ places: [Place], in map: MKMapView) {
            rectIDs = places.map(\.id)
            for p in places where byID[p.id] == nil { byID[p.id] = makeAnnotation(p, visited: visited.contains(p.id)) }
            // The annotation table keeps only what can still be shown (the map's own set is `present`).
            let keep = Set(rectIDs).union(present).union(visited).union(parent.selectedID.map { [$0] } ?? [])
            for id in byID.keys where !keep.contains(id) { byID[id] = nil }
            syncAnnotations(map)
        }

        private func ensureVisitedAnnotations() {
            for id in visited where byID[id] == nil {
                if let p = parent.catalog.place(id: id), visitedBelongs(p) { byID[id] = makeAnnotation(p, visited: true) }
            }
        }

        private var appliedInset: CGFloat = .nan
        private var marginUpdatePending = false

        /// The card height only moves the Maps logo: apply it when it changed by more than 1 pt, on the next tick, never inside the SwiftUI update.
        private func updateMargins(_ map: MKMapView) {
            let target = parent.bottomInset + 8
            guard appliedInset.isNaN || abs(target - appliedInset) > 1, !marginUpdatePending else { return }
            marginUpdatePending = true
            DispatchQueue.main.async { [weak self, weak map] in
                guard let self, let map else { return }
                self.marginUpdatePending = false
                let inset = self.parent.bottomInset + 8
                self.appliedInset = inset
                map.layoutMargins = UIEdgeInsets(top: 0, left: 0, bottom: inset, right: 0)
            }
        }

        /// The shown set changed while the map is live (an interest, a category chip, the scope). The annotations are replaced as a whole,
        /// in two steps in different run loop turns: MapKit's clustering can stay off after a large incremental removal, and re-adding in
        /// the same pass as the removal was already known to leave it off. The marker glyphs follow the new filter.
        private func rebuild(_ map: MKMapView) {
            appliedEnabled = parent.enabled; appliedGroups = parent.groups
            appliedScope = parent.scope; appliedHome = parent.homeCountry
            // Step 1: take every place annotation off the map (the selected one stays, it is re-added by the sync).
            syncTask?.cancel(); syncVersion += 1
            // The selected annotation stays on the map (removing it would make MapKit report a deselect and clear the selection).
            let selected = parent.selectedID
            let onMap = map.annotations.filter { ($0 as? PlaceAnnotation).map { $0.placeID != selected } ?? false }
            if !onMap.isEmpty { map.removeAnnotations(onMap) }
            let kept = selected.flatMap { id in present.contains(id) ? byID[id] : nil }
            present = kept.map { [$0.placeID] } ?? []
            rectIDs = []
            // A fresh table: new annotations carry the glyph of the new filter (the kept selected one keeps its own).
            byID = kept.map { [$0.placeID: $0] } ?? [:]
            ensureVisitedAnnotations()
            // Step 2: query and add the new set on a later turn.
            requestRefresh(map, after: .milliseconds(80))
        }

        private func load(_ map: MKMapView) {
            ensureVisitedAnnotations()
            // The visited places are on the map at once; the rectangle's places follow as soon as the query answers.
            present = Set(byID.keys)
            map.addAnnotations(byID.values.map { $0 })
            requestRefresh(map, after: .zero)
        }

        /// Everything that must be on the map right now, from current state only.
        private func desiredIDs() -> Set<String> {
            var wanted = Set(rectIDs).union(visited.filter { byID[$0] != nil })
            if let sel = parent.selectedID { wanted.insert(sel) }
            return wanted
        }

        /// The only two places that touch MapKit's annotation set; both are idempotent against `present`.
        private func addToMap(_ map: MKMapView, ids: [String]) {
            let list = ids.filter { !present.contains($0) }.compactMap { byID[$0] }
            guard !list.isEmpty else { return }
            map.addAnnotations(list)
            present.formUnion(list.map(\.placeID))
        }

        private func removeFromMap(_ map: MKMapView, ids: [String]) {
            let list = ids.filter { present.contains($0) && $0 != parent.selectedID }.compactMap { byID[$0] }
            guard !list.isEmpty else { return }
            map.removeAnnotations(list)
            present.subtract(list.map(\.placeID))
        }

        private var syncTask: Task<Void, Never>?
        private var quietTask: Task<Void, Never>?
        private var syncVersion = 0

        /// A camera change started: nothing touches annotations until it ended and the camera rested (`debounce`).
        func cameraWillChange() {

            quietTask?.cancel(); quietTask = nil
            refreshTask?.cancel(); refreshVersion += 1
            syncTask?.cancel(); syncVersion += 1
        }

        func cameraDidChange(_ map: MKMapView) {
            quietTask?.cancel()
            quietTask = Task { @MainActor [weak self, weak map] in
                try? await Task.sleep(for: .milliseconds(150))
                guard !Task.isCancelled, let self, let map else { return }
                self.requestRefresh(map, after: Self.debounce - .milliseconds(150))
            }
        }

        /// One serialized path: bring `present` in line with `desiredIDs()`. A newer request replaces the running one (version token);
        /// every step re-reads the current state on the main actor.
        private func syncAnnotations(_ map: MKMapView, after delay: Duration? = nil) {
            syncTask?.cancel()
            syncVersion += 1
            let version = syncVersion
            syncTask = Task { @MainActor [weak self, weak map] in
                if let delay { try? await Task.sleep(for: delay) }
                guard !Task.isCancelled, let self, let map, version == self.syncVersion else { return }
                let desired = self.desiredIDs()
                // Removals and the first batch of additions go out in the same tick.
                self.removeFromMap(map, ids: Array(self.present.subtracting(desired)))
                var pending = Array(desired.subtracting(self.present))
                while !pending.isEmpty {
                    let batch = Array(pending.prefix(500)); pending.removeFirst(batch.count)
                    self.addToMap(map, ids: batch)
                    if pending.isEmpty { break }
                    await Task.yield()
                    // A newer request or a gesture took over: it recomputes from the current state.
                    guard !Task.isCancelled, version == self.syncVersion else { return }
                }
                self.verify(map)
            }
        }

        /// `present` must equal what MapKit holds; in Release a mismatch is repaired from the map.
        private func verify(_ map: MKMapView) {
            let real = Set(map.annotations.compactMap { ($0 as? PlaceAnnotation)?.placeID })
            guard real != present else { return }
            assertionFailure("present set diverged from the map")
            present = real
        }

        private func updateVisited(_ map: MKMapView, new: Set<String>) {
            let changed = visited.symmetricDifference(new)
            visited = new
            for id in changed {
                let on = new.contains(id)
                if byID[id] == nil, on, let p = parent.catalog.place(id: id), visitedBelongs(p) { byID[id] = makeAnnotation(p, visited: true) }
                guard let a = byID[id] else { continue }
                a.isVisited = on
                if !present.contains(id) {
                    if on { addToMap(map, ids: [id]) }
                } else if !on && !desiredIDs().contains(id) {
                    removeFromMap(map, ids: [id])
                } else {
                    // The view class depends on the visited flag: take the annotation out and put it back in the same tick
                    // so MapKit dequeues the right class (a view's clusteringIdentifier is never changed).
                    let wasSelected = parent.selectedID == id
                    map.removeAnnotation(a)
                    map.addAnnotation(a)
                    if wasSelected { syncingSelection = true; map.selectAnnotation(a, animated: false); syncingSelection = false }
                }
            }
            // Outside the SwiftUI update and any MapKit callback.
            DispatchQueue.main.async { [weak self, weak map] in
                guard let self, let map else { return }
                self.refreshViews(map)
            }
        }

        /// Only live views are touched; hidden members pick the flag up when their view is created.
        private func refreshViews(_ map: MKMapView) {
            for id in present { (byID[id].flatMap { map.view(for: $0) } as? PlaceAnnotationView)?.refresh() }
            for v in PlaceClusterView.weakTable.allObjects { v.refresh() }
        }

        private func syncSelection(_ map: MKMapView) {
            let current = (map.selectedAnnotations.first as? PlaceAnnotation)?.placeID
            guard current != parent.selectedID else { return }
            syncingSelection = true
            defer { syncingSelection = false }
            if let id = parent.selectedID, let a = byID[id] {
                addToMap(map, ids: [id])
                map.selectAnnotation(a, animated: true)
            }
            else if let a = map.selectedAnnotations.first { map.deselectAnnotation(a, animated: true) }
        }

        // MARK: delegate

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let place = annotation as? PlaceAnnotation {
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: place.isVisited ? VisitedPinView.visitedReuseID : PlaceAnnotationView.reuseID, for: annotation)
                // Every returned view, new or recycled, carries its clustering identifier (a recycled view must not lose it).
                (view as? PlaceAnnotationView)?.configure()
                return view
            }
            if annotation is MKClusterAnnotation {
                return mapView.dequeueReusableAnnotationView(withIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier, for: annotation)
            }
            return nil
        }

        /// Every unvisited place view must cluster (DEBUG check; the views are repaired in Release).
        func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {
            for v in views {
                guard let pv = v as? PlaceAnnotationView, let place = pv.annotation as? PlaceAnnotation, !place.isVisited else { continue }
                if pv.clusteringIdentifier == nil { assertionFailure("place view without a clusteringIdentifier"); pv.configure() }
            }
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
            if let cluster = annotation as? MKClusterAnnotation {
                mapView.deselectAnnotation(cluster, animated: false)
                zoom(mapView, into: cluster)
            } else if let place = annotation as? PlaceAnnotation, !syncingSelection {
                withAnimation(.snappy) { parent.selectedID = place.placeID }
            }
        }

        func mapView(_ mapView: MKMapView, didDeselect annotation: MKAnnotation) {
            guard annotation is PlaceAnnotation, !syncingSelection else { return }
            // A tap on another marker deselects first and selects right after: decide on the next tick.
            DispatchQueue.main.async { [weak self, weak mapView] in
                guard let self, let mapView, mapView.selectedAnnotations.isEmpty, self.parent.selectedID != nil else { return }
                withAnimation(.snappy) { self.parent.selectedID = nil }
            }
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) { cameraWillChange() }
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) { cameraDidChange(mapView) }

        private func zoom(_ map: MKMapView, into cluster: MKClusterAnnotation) {
            let members = cluster.memberAnnotations
            var rect = MKMapRect.null
            for m in members {
                let p = MKMapPoint(m.coordinate)
                rect = rect.union(MKMapRect(x: p.x, y: p.y, width: 0, height: 0))
            }
            let meters = MKMetersPerMapPointAtLatitude(cluster.coordinate.latitude)
            if rect.width * meters < 150 && rect.height * meters < 150 {
                parent.onStackedCluster(members.compactMap { ($0 as? PlaceAnnotation)?.placeID })
                return
            }
            let visible = map.visibleMapRect
            if rect.width > visible.width / 1.8 || rect.height > visible.height / 1.8 {
                // Fitting would barely zoom: zoom in on the cluster instead so the next tap always makes progress.
                let c = MKMapPoint(cluster.coordinate), w = visible.width / 2.4, h = visible.height / 2.4
                rect = MKMapRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
            }
            let pad = UIEdgeInsets(top: 90, left: 50, bottom: 90 + parent.bottomInset, right: 50)
            map.setVisibleMapRect(rect, edgePadding: pad, animated: !parent.reduceMotion)
        }
    }
}

// MARK: compass

struct MapCompassButton: UIViewRepresentable {
    let handle: MapHandle
    func makeUIView(context: Context) -> MKCompassButton {
        let b = MKCompassButton(mapView: handle.mapView)
        b.compassVisibility = .adaptive
        return b
    }
    func updateUIView(_ uiView: MKCompassButton, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: MKCompassButton, context: Context) -> CGSize? { CGSize(width: 44, height: 44) }
}
