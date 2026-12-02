import CoreLocation
import MapKit
import OSLog

/// Shows up in Xcode's console (filter for "PlaceSearch").
private let log = Logger(subsystem: "edu.is543.WhatsGood", category: "PlaceSearch")

/// What a search found, and how many of its Apple Maps queries failed.
struct PlaceSearchResult {
    let restaurants: [Restaurant]
    let failedQueries: Int
}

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
    func search(text: String?, near center: CLLocationCoordinate2D, radiusMiles: Double) async throws -> PlaceSearchResult {
        let queries: [String]
        if let text, !text.trimmingCharacters(in: .whitespaces).isEmpty {
            queries = [text]
        } else {
            queries = ["restaurants", "fast food", "coffee"]
        }
        let meters = max(radiusMiles, 1) * 1609.344 * 2 // region is width/height, not radius

        let region = MKCoordinateRegion(center: center, latitudinalMeters: meters, longitudinalMeters: meters)
        // Note: no `pointOfInterestFilter` on the requests. On current iOS,
        // combining it with a text query makes Apple Maps return "nothing
        // found", and it cuts the points-of-interest search from ~50 places
        // to ~2. We filter by category ourselves below instead.
        let browsing = queries.count > 1

        // `withTaskGroup` runs one child task per query at the same time and
        // lets us collect the results as they finish. Each child returns a
        // `Result`, so one failed query doesn't throw away the others.
        let outcomes = await withTaskGroup(of: Result<[MKMapItem], Error>.self) { group in
            for query in queries {
                group.addTask {
                    let request = MKLocalSearch.Request()
                    request.naturalLanguageQuery = query
                    request.resultTypes = .pointOfInterest
                    request.region = region
                    if #available(iOS 18.0, *) {
                        // Only return places inside the region. Without this,
                        // Apple Maps treats the region as a hint and may
                        // return popular places in a city 40 miles away.
                        request.regionPriority = .required
                    }
                    return await Self.run(request, label: query)
                }
            }
            if browsing {
                // Plus every eatery right around the user: a strict
                // points-of-interest search (Apple caps its radius).
                group.addTask {
                    let radius = min(radiusMiles * 1609.344, MKLocalPointsOfInterestRequest.maxRadius)
                    let request = MKLocalPointsOfInterestRequest(center: center, radius: radius)
                    return await Self.run(request, label: "points of interest")
                }
            }
            var all: [Result<[MKMapItem], Error>] = []
            for await outcome in group { all.append(outcome) }
            return all
        }

        // Use whatever succeeded. Only fail if every query failed.
        let succeeded = outcomes.compactMap { try? $0.get() }
        if succeeded.isEmpty, case .failure(let error)? = outcomes.first {
            throw error
        }
        // Keep only places to eat (drops grocery stores, gas stations, ...).
        let results = succeeded.flatMap { $0 }.filter { item in
            item.pointOfInterestCategory.map(Self.categories.contains) ?? false
        }
        let failed = outcomes.count - succeeded.count

        // The same place can come back from more than one query.
        var seen = Set<String>()
        let unique = results.compactMap(Self.restaurant(from:)).filter { seen.insert($0.id).inserted }
        log.info("Search near \(center.latitude), \(center.longitude) r=\(radiusMiles) mi: \(unique.count) places, \(failed) of \(outcomes.count) queries failed")
        return PlaceSearchResult(restaurants: unique, failedQueries: failed)
    }

    /// Runs one search. "No results" is an empty list, not an error.
    /// Apple Maps limits how many searches an app may run per minute; if
    /// we're throttled, wait a moment and try once more.
    private static func run(_ request: MKLocalSearch.Request, label: String) async -> Result<[MKMapItem], Error> {
        await run(label: label) { MKLocalSearch(request: request) }
    }

    private static func run(_ request: MKLocalPointsOfInterestRequest, label: String) async -> Result<[MKMapItem], Error> {
        await run(label: label) { MKLocalSearch(request: request) }
    }

    private static func run(label: String, _ makeSearch: () -> MKLocalSearch) async -> Result<[MKMapItem], Error> {
        for attempt in 0..<2 {
            do {
                let items = try await makeSearch().start().mapItems
                log.info("'\(label)': \(items.count) results")
                return .success(items)
            } catch let error as MKError where error.code == .placemarkNotFound {
                log.info("'\(label)': no results")
                return .success([])
            } catch let error as MKError where error.code == .loadingThrottled && attempt == 0 {
                log.error("'\(label)': throttled by Apple Maps, retrying in 2 s")
                try? await Task.sleep(for: .seconds(2))
            } catch {
                log.error("'\(label)' failed: \(error.localizedDescription) (\(String(describing: error)))")
                return .failure(error)
            }
        }
        log.error("'\(label)': still throttled after retry")
        return .failure(MKError(.loadingThrottled))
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
