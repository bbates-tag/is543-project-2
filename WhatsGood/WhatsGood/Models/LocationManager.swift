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
    /// True until the first real location fix replaces the BYU anchor.
    @ObservationIgnored private var isUsingFallbackAnchor = true

    var current: CLLocation { location ?? Self.byu }

    /// Where the last Apple Maps search was centered. It only moves when the
    /// user has moved more than ~half a mile, so GPS jitter and small walks
    /// don't trigger new searches (Apple Maps limits searches per minute).
    private(set) var searchAnchor: CLLocation = LocationManager.byu
    private static let reSearchDistance: CLLocationDistance = 800
    var isUsingFallback: Bool { location == nil }

    /// Whether it's worth searching yet: we have a real fix, or location is
    /// denied (BYU it is), or we've waited 5 s without one. Prevents a wasted
    /// search around BYU while the first GPS fix is still on its way.
    var isReadyForSearch: Bool { location != nil || isDenied || waitedTooLong }
    private var waitedTooLong = false
    var isDenied: Bool { authorization == .denied || authorization == .restricted }

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        // Sorting restaurants doesn't need GPS precision; this saves battery.
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        // Only report a new location after moving ~100 m, so the list
        // re-sorts as you move without updating constantly.
        manager.distanceFilter = 100
    }

    /// Asks for permission the first time, then keeps the location current
    /// while the app is open (updates stop when the app is in the background).
    func start() {
        Task {
            try? await Task.sleep(for: .seconds(5))
            waitedTooLong = true
        }
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization() // shows the system prompt
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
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
                self.manager.startUpdatingLocation()
            } else {
                self.manager.stopUpdatingLocation()
                self.location = nil // fall back to BYU
                self.searchAnchor = Self.byu
                self.isUsingFallbackAnchor = true
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            self.location = latest
            if self.isUsingFallbackAnchor
                || latest.distance(from: self.searchAnchor) > Self.reSearchDistance {
                self.searchAnchor = latest
                self.isUsingFallbackAnchor = false
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Not fatal: we simply keep the last known location (or BYU).
    }
}
