import CoreLocation
import Observation

/// Wraps CLLocationManager so SwiftUI can observe the user's location.
///
/// CoreLocation reports back through a *delegate* (callback methods), not
/// async/await. Those callbacks may arrive on any thread, so each one hops
/// to the main actor with `Task { @MainActor in ... }` before changing
/// properties the UI reads.
///
/// If the user denies permission (or we don't have a fix yet), `current`
/// falls back to BYU campus so distances still make sense.
@MainActor
@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {
    /// BYU campus (Provo, UT): the fallback when location is unavailable.
    static let byu = CLLocation(latitude: 40.2518, longitude: -111.6493)

    private(set) var location: CLLocation?
    private(set) var authorization: CLAuthorizationStatus

    @ObservationIgnored private let manager = CLLocationManager()

    var current: CLLocation { location ?? Self.byu }
    var isUsingFallback: Bool { location == nil }
    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        // Sorting restaurants doesn't need GPS precision; this saves battery.
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Asks for permission the first time, then requests one location fix.
    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization() // shows the system prompt
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break // denied/restricted: keep using BYU
        }
    }

    /// Distance in miles from the user (or BYU) to a coordinate.
    func miles(toLatitude latitude: Double, longitude: Double) -> Double {
        let meters = current.distance(from: CLLocation(latitude: latitude, longitude: longitude))
        return meters / 1609.344
    }

    // MARK: CLLocationManagerDelegate
    // `nonisolated` because CoreLocation calls these outside the main actor.

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in self.location = latest }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Not fatal: we simply keep the last known location (or BYU).
    }
}
