import CoreLocation
import MapKit

/// Finds real restaurants with Apple Maps (`MKLocalSearch`). No API key or
/// account is needed: MapKit is built into iOS.
///
/// Results are turned into `Restaurant` values that are *not* saved in our
/// database yet (`dbID == nil`). AppState saves one the first time someone
/// adds a dish to it.
struct PlaceSearchService {

    /// Apple Maps categories that count as "somewhere to eat".
    private static let categories: [MKPointOfInterestCategory] = [
        .restaurant, .cafe, .bakery, .brewery, .winery,
    ]

    /// Searches around `center`. With no `text`, it looks for restaurants in
    /// general; with text ("ramen", "Cubby's") it searches for that.
    /// A couple of queries run in parallel and are merged, because one Apple
    /// Maps query returns a limited number of places.
    func search(text: String?, near center: CLLocationCoordinate2D, radiusMiles: Double) async throws -> [Restaurant] {
        let queries: [String]
        if let text, !text.trimmingCharacters(in: .whitespaces).isEmpty {
            queries = [text]
        } else {
            queries = ["restaurants", "food", "coffee"]
        }
        let meters = max(radiusMiles, 1) * 1609.344 * 2 // region is width/height, not radius

        let region = MKCoordinateRegion(center: center, latitudinalMeters: meters, longitudinalMeters: meters)
        let filter = MKPointOfInterestFilter(including: Self.categories)
        let browsing = queries.count > 1

        // `withThrowingTaskGroup` runs one child task per query at the same
        // time and lets us collect the results as they finish.
        let results = try await withThrowingTaskGroup(of: [MKMapItem].self) { group in
            for query in queries {
                group.addTask {
                    let request = MKLocalSearch.Request()
                    request.naturalLanguageQuery = query
                    request.resultTypes = .pointOfInterest
                    request.pointOfInterestFilter = filter
                    request.region = region
                    if #available(iOS 18.0, *) {
                        // Only return places inside the region. Without this,
                        // Apple Maps treats the region as a hint and may
                        // return popular places in a city 40 miles away.
                        request.regionPriority = .required
                    }
                    return try await Self.run(MKLocalSearch(request: request))
                }
            }
            if browsing {
                // Plus every eatery right around the user: a strict
                // points-of-interest search (Apple caps its radius).
                group.addTask {
                    let radius = min(radiusMiles * 1609.344, MKLocalPointsOfInterestRequest.maxRadius)
                    let request = MKLocalPointsOfInterestRequest(center: center, radius: radius)
                    request.pointOfInterestFilter = filter
                    return try await Self.run(MKLocalSearch(request: request))
                }
            }
            var all: [MKMapItem] = []
            for try await items in group { all += items }
            return all
        }

        // The same place can come back from more than one query.
        var seen = Set<String>()
        return results.compactMap(Self.restaurant(from:)).filter { seen.insert($0.id).inserted }
    }

    /// Runs one search; "no results" is an empty list, not an error.
    private static func run(_ search: MKLocalSearch) async throws -> [MKMapItem] {
        do {
            return try await search.start().mapItems
        } catch let error as MKError where error.code == .placemarkNotFound {
            return []
        }
    }

    /// Converts an Apple Maps result into our model.
    static func restaurant(from item: MKMapItem) -> Restaurant? {
        let placemark = item.placemark
        let coordinate = placemark.coordinate
        guard let name = item.name, CLLocationCoordinate2DIsValid(coordinate) else { return nil }

        return Restaurant(
            id: placeID(for: item, name: name, coordinate: coordinate),
            dbID: nil,
            name: name,
            address: shortAddress(placemark),
            cuisine: label(for: item.pointOfInterestCategory),
            priceLevel: nil,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        )
    }

    /// Apple's stable place identifier (iOS 18+). On older iOS, fall back to
    /// name + rounded coordinates, which is stable enough for the same place.
    private static func placeID(for item: MKMapItem, name: String, coordinate: CLLocationCoordinate2D) -> String {
        if #available(iOS 18.0, *), let identifier = item.identifier {
            return identifier.rawValue
        }
        let lat = (coordinate.latitude * 10_000).rounded() / 10_000
        let lon = (coordinate.longitude * 10_000).rounded() / 10_000
        return "name:\(name.lowercased())@\(lat),\(lon)"
    }

    /// "1230 N University Ave, Provo"
    private static func shortAddress(_ placemark: MKPlacemark) -> String {
        let street = [placemark.subThoroughfare, placemark.thoroughfare]
            .compactMap { $0 }.joined(separator: " ")
        return [street, placemark.locality ?? ""]
            .filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private static func label(for category: MKPointOfInterestCategory?) -> String {
        switch category {
        case .cafe: "Café"
        case .bakery: "Bakery"
        case .brewery: "Brewery"
        case .winery: "Winery"
        default: "Restaurant"
        }
    }
}
