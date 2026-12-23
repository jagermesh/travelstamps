import CoreLocation
import Foundation
import Observation

/// Why a check-in fix failed. The message is plain text for the user.
enum CheckInFailure: Error, Equatable {
    case denied, unavailable, timedOut

    var message: String {
        switch self {
        case .denied: "Location is off for Roampass. You can turn it on in Settings."
        case .unavailable: "Your position is not available right now. Try again in a moment."
        case .timedOut: "Could not find your position in time. Try again with a clearer view of the sky."
        }
    }
}

enum CheckInResult {
    case found(GeoPosition, [CheckInMatch])
    case failed(CheckInFailure)
}

/// Check-in data and position. The boundaries (the `geo` table of `roampass.sqlite`, optional) and the per-place areas (`areaSquareKm` from the shared
/// details database,
/// optional) load once, off the main thread, on first use. A missing or damaged table means no boundaries or areas, never a crash.
/// The position is one fix per tap, used on this device only and never stored or sent.
@MainActor @Observable
final class CheckInService {
    private(set) var isLocating = false
    /// The shared details store the areas come from; set once by the app.
    @ObservationIgnored var detailsLoader: DetailsLoader?
    @ObservationIgnored private var matcher: CheckInMatcher?
    @ObservationIgnored private var matcherTask: Task<CheckInMatcher, Never>?
    @ObservationIgnored private lazy var locator = OneShotLocator()

    func matcher(catalog: Catalog) async -> CheckInMatcher {
        if let matcher { return matcher }
        let task: Task<CheckInMatcher, Never>
        if let matcherTask { task = matcherTask } else {
            let ids = catalog.places.filter { !$0.retired && !$0.umbrella }.map(\.id)
            let detailsLoader = detailsLoader
            task = Task.detached(priority: .userInitiated) {
                let details = await detailsLoader?.catalog()
                let areas = details.map { CheckInAreas.table(from: $0, placeIDs: ids) } ?? [:]
                let boundaries = Bundle.main.url(forResource: "roampass", withExtension: "sqlite")
                    .flatMap { try? GeoBoundaries(databaseAt: $0) } ?? GeoBoundaries()
                return CheckInMatcher(catalog: catalog, boundaries: boundaries, areasKm2: areas)
            }
            matcherTask = task
        }
        let built = await task.value
        matcher = built
        return built
    }

    /// One fix, then the places that position is at.
    func locateAndMatch(catalog: Catalog) async -> CheckInResult {
        guard !isLocating else { return .failed(.unavailable) }
        isLocating = true
        defer { isLocating = false }
        async let built = matcher(catalog: catalog)
        let fix = await locator.fix()
        let m = await built
        switch fix {
        case .success(let position): return .found(position, m.matches(at: position))
        case .failure(let failure): return .failed(failure)
        }
    }
}

/// A single `requestLocation` fix with a 10 second limit.
@MainActor
final class OneShotLocator: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<Result<GeoPosition, CheckInFailure>, Never>?
    private var timeout: Task<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func fix() async -> Result<GeoPosition, CheckInFailure> {
        guard continuation == nil else { return .failure(.unavailable) }
        switch manager.authorizationStatus {
        case .denied, .restricted: return .failure(.denied)
        default: break
        }
        return await withCheckedContinuation { (c: CheckedContinuation<Result<GeoPosition, CheckInFailure>, Never>) in
            continuation = c
            timeout = Task { [weak self] in
                try? await Task.sleep(for: .seconds(10))
                guard !Task.isCancelled else { return }
                self?.finish(.failure(.timedOut))
            }
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            default: manager.requestLocation()
            }
        }
    }

    private func finish(_ result: Result<GeoPosition, CheckInFailure>) {
        timeout?.cancel()
        timeout = nil
        guard let c = continuation else { return }
        continuation = nil
        c.resume(returning: result)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard self.continuation != nil else { return }
            switch status {
            case .denied, .restricted: self.finish(.failure(.denied))
            case .authorizedWhenInUse, .authorizedAlways: self.manager.requestLocation()
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last, last.horizontalAccuracy >= 0 else {
            Task { @MainActor in self.finish(.failure(.unavailable)) }
            return
        }
        let position = GeoPosition(latitude: last.coordinate.latitude, longitude: last.coordinate.longitude,
                                   horizontalAccuracy: last.horizontalAccuracy)
        Task { @MainActor in self.finish(.success(position)) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let denied = (error as? CLError)?.code == .denied
        Task { @MainActor in self.finish(.failure(denied ? .denied : .unavailable)) }
    }
}
