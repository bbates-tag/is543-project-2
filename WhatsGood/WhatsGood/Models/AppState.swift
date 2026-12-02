import Foundation
import CoreLocation
import Observation
import Supabase

// MARK: - Navigation types

/// A destination you can push onto a `NavigationStack` (iPhone).
/// Storing the *id* (not the whole struct) means the destination screen
/// always looks up the latest data, so edits show up immediately.
enum Route: Hashable {
    case restaurant(String)
    case dish(String)
}

/// The tabs (iPhone: bottom tab bar; iPad: tab bar at the top).
enum AppTab: Hashable {
    case explore, myReviews, profile
}

/// Which dish the Add/Edit Review sheet is for. `.sheet(item:)` needs an
/// `Identifiable` value: when it's non-nil the sheet shows, when it goes
/// back to nil the sheet closes.
struct ReviewTarget: Identifiable, Hashable {
    let dishID: String
    var id: String { dishID }
}

/// What the Add/Edit Dish sheet is for.
enum DishFormTarget: Identifiable, Hashable {
    case add(restaurantID: String)
    case edit(dishID: String)

    var id: String {
        switch self {
        case .add(let id): "add-\(id)"
        case .edit(let id): "edit-\(id)"
        }
    }
}

/// Where a screen's data is in its trip from the server.
enum LoadState: Equatable {
    case idle, loading, loaded
    case failed(String)

    var isFailure: Bool {
        if case .failed = self { true } else { false }
    }
}

// MARK: - AppState

/// The single source of truth for the app.
///
/// `@Observable` (iOS 17+, the Observation framework) makes SwiftUI watch
/// this class automatically: any view that *reads* a property in its `body`
/// re-renders when that property changes.
///
/// `@MainActor` means every property and method runs on the main thread, so
/// after an `await` on a network call we can update UI state safely.
///
/// It's created once in `WhatsGoodApp` and handed down with
/// `.environment(appState)`. Views read it with
/// `@Environment(AppState.self) private var appState` and call its async
/// methods; AppState calls the services in `Backend`.
@MainActor
@Observable
final class AppState {

    enum AuthStatus: Equatable {
        /// Checking the keychain for a saved session at launch.
        case restoring
        case signedOut
        case signedIn
    }

    // Backend (nil when Secrets.plist is missing — RootView explains)
    @ObservationIgnored let backend: Backend?
    var isConfigured: Bool { backend != nil }

    // Auth
    var authStatus: AuthStatus
    var currentUserID = ""
    var email = ""
    var profile: Profile?

    // Data
    /// Restaurants saved in our database (each has dishes), with their dishes.
    var restaurants: [Restaurant] = []
    /// Real places from the latest Apple Maps search (not saved yet).
    var places: [Restaurant] = []
    /// Where the Apple Maps search is in its trip.
    var placesState: LoadState = .idle
    /// The search text the current `places` were found with ("" = nearby).
    private(set) var placesQuery = ""
    /// Recent Apple Maps results, so switching the distance filter back and
    /// forth doesn't repeat searches. Cleared on pull-to-refresh.
    @ObservationIgnored private var placeCache: [PlaceQuery: [Restaurant]] = [:]
    /// True when some (not all) Apple Maps queries in the last search failed,
    /// so the list may be missing places.
    var placesIncomplete = false
    var myReviews: [Review] = []
    var loadState: LoadState = .idle
    /// Which dishes' reviews are being fetched right now.
    var loadingReviewsFor: Set<String> = []

    // Location
    let location = LocationManager()

    // Explore filters (shared by iPhone list and iPad sidebar)
    var searchText = ""
    var maxDistance: DistanceFilter = .twentyFive

    // iPhone navigation
    var selectedTab: AppTab = .explore
    var explorePath: [Route] = []
    var myReviewsPath: [Route] = []

    // iPad navigation
    /// Explore tab: the restaurant picked in the sidebar, and its dish.
    var selectedRestaurantID: String?
    var selectedDishID: String?
    /// My Reviews tab: the dish whose review is picked.
    var selectedReviewDishID: String?

    // Sheets and alerts
    var reviewTarget: ReviewTarget?
    var dishFormTarget: DishFormTarget?
    /// Shown as an alert by RootView. Set it to report a failed action.
    var alertMessage: String?

    init(backend: Backend? = Backend.shared) {
        self.backend = backend
        self.authStatus = backend == nil ? .signedOut : .restoring
    }

    // MARK: Lookups

    /// Looks up a restaurant by its Apple Maps id *or* its database id
    /// (dishes store the database id in `restaurantID`).
    func restaurant(id: String) -> Restaurant? {
        allRestaurants.first { $0.id == id || $0.dbID == id }.map(withDistance)
    }

    /// Apple Maps results merged with saved restaurants. A place that is
    /// saved shows the saved copy (which has its dishes attached), and saved
    /// restaurants Apple Maps didn't return this time are still included.
    var allRestaurants: [Restaurant] {
        let savedByPlace = Dictionary(restaurants.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let fromMaps = places.map { savedByPlace[$0.id] ?? $0 }
        let mapIDs = Set(places.map(\.id))
        return fromMaps + restaurants.filter { !mapIDs.contains($0.id) }
    }

    func dish(id: String) -> Dish? {
        for restaurant in restaurants {
            if let dish = restaurant.dishes.first(where: { $0.id == id }) { return dish }
        }
        return nil
    }

    func isMine(_ dish: Dish) -> Bool { dish.createdBy == currentUserID }

    /// Restaurants that match the search text and are within the distance
    /// filter, nearest first. Reading `location` here means SwiftUI re-sorts
    /// the list automatically when a new GPS fix arrives.
    var filteredRestaurants: [Restaurant] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        // Places Apple Maps returned for this exact search text count as
        // matches even if the name doesn't contain it ("ramen" finds a place
        // called "Koko"). Saved restaurants also match on their dish names.
        let mapMatches = query.isEmpty || placesQuery == query ? Set(places.map(\.id)) : []
        return allRestaurants
            .map(withDistance)
            .filter { $0.distanceMiles <= maxDistance.rawValue }
            .filter { restaurant in
                query.isEmpty
                || mapMatches.contains(restaurant.id)
                || restaurant.name.localizedCaseInsensitiveContains(query)
                || restaurant.dishes.contains { $0.name.localizedCaseInsensitiveContains(query) }
            }
            .sorted { $0.distanceMiles < $1.distanceMiles }
    }

    /// Miles to the closest restaurant found, ignoring the distance filter.
    /// Used to explain an empty list.
    var nearestRestaurantMiles: Double? {
        allRestaurants.map(withDistance).map(\.distanceMiles).min()
    }

    // MARK: - Apple Maps search

    /// What the Apple Maps search depends on. Views run
    /// `.task(id: appState.placeQuery) { await appState.searchPlaces() }`, so
    /// SwiftUI re-runs the search (and cancels a stale one) whenever this
    /// changes. Coordinates are rounded to ~1 km so small GPS jitter
    /// doesn't trigger new searches.
    struct PlaceQuery: Hashable {
        let latitude: Double
        let longitude: Double
        let miles: Double
        let text: String
        /// Part of the id so the search runs once the location is settled.
        let locationReady: Bool
    }

    var placeQuery: PlaceQuery {
        let here = location.searchAnchor.coordinate
        return PlaceQuery(latitude: here.latitude,
                          longitude: here.longitude,
                          miles: maxDistance.rawValue,
                          text: searchText.trimmingCharacters(in: .whitespaces),
                          locationReady: location.isReadyForSearch)
    }

    /// True while the search box has text that Apple Maps hasn't answered yet
    /// (typing, or the request is in flight). The list shows a spinner
    /// instead of "No Results" during that time.
    var isSearchPending: Bool {
        let text = searchText.trimmingCharacters(in: .whitespaces)
        return !text.isEmpty && text != placesQuery && !placesState.isFailure
    }

    /// Searches Apple Maps around the user (or BYU) for `placeQuery`.
    /// `force` skips the cache (pull-to-refresh, Try Again).
    func searchPlaces(force: Bool = false) async {
        guard let backend, authStatus == .signedIn else { return }
        let query = placeQuery
        // Don't spend a search on the BYU fallback while the GPS fix is
        // still coming; the task re-runs when `locationReady` flips.
        guard query.locationReady else { return }
        if force { placeCache = [:] }
        if let cached = placeCache[query] {
            places = cached
            placesQuery = query.text
            placesState = .loaded
            placesIncomplete = false
            return
        }
        if !query.text.isEmpty {
            // Wait until typing pauses. If another keystroke changes the
            // query, SwiftUI cancels this task and the sleep throws.
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
        }
        if places.isEmpty || placesState.isFailure { placesState = .loading }
        do {
            let result = try await backend.places.search(
                text: query.text.isEmpty ? nil : query.text,
                near: CLLocationCoordinate2D(latitude: query.latitude, longitude: query.longitude),
                radiusMiles: query.miles)
            try Task.checkCancellation()
            places = result.restaurants
            placesQuery = query.text
            placesState = .loaded
            placesIncomplete = result.failedQueries > 0
            // Only remember complete results, so a retry can fill the gaps.
            if !placesIncomplete { placeCache[query] = result.restaurants }
        } catch is CancellationError {
        } catch {
            placesState = .failed("Couldn't search Apple Maps. \(friendlyMessage(for: error))")
        }
    }

    private func withDistance(_ restaurant: Restaurant) -> Restaurant {
        var copy = restaurant
        copy.distanceMiles = location.miles(toLatitude: restaurant.latitude, longitude: restaurant.longitude)
        return copy
    }

    func myReview(forDish dishID: String) -> Review? {
        myReviews.first { $0.dishID == dishID }
    }

    // MARK: - Auth

    /// Runs for the life of the app (started by `.task` in WhatsGoodApp).
    ///
    /// `authStateChanges` is an AsyncSequence: the `for await` loop wakes up
    /// every time Supabase Auth reports an event. The first event is
    /// `.initialSession`, which carries the session saved in the keychain
    /// (or nil) — that's how "stay signed in between launches" works.
    func listenForAuthChanges() async {
        guard let backend else { return }
        for await (event, session) in backend.client.auth.authStateChanges {
            switch event {
            case .initialSession, .signedIn, .tokenRefreshed, .userUpdated:
                if let session {
                    await didSignIn(user: session.user)
                } else {
                    didSignOut()
                }
            case .signedOut, .userDeleted:
                didSignOut()
            default:
                break
            }
        }
    }

    private func didSignIn(user: User) async {
        let id = user.id.uuidString.lowercased()
        email = user.email ?? ""
        guard id != currentUserID || authStatus != .signedIn else { return } // token refresh
        currentUserID = id
        authStatus = .signedIn
        location.start()
        await loadAll()
    }

    private func didSignOut() {
        authStatus = .signedOut
        currentUserID = ""
        email = ""
        profile = nil
        restaurants = []
        places = []
        placesState = .idle
        placesIncomplete = false
        placesQuery = ""
        myReviews = []
        loadState = .idle
        explorePath = []
        myReviewsPath = []
        selectedTab = .explore
        selectedRestaurantID = nil
        selectedDishID = nil
        selectedReviewDishID = nil
        reviewTarget = nil
        dishFormTarget = nil
    }

    /// Returns true if the user is signed in, false if they must confirm
    /// their email first. Throws on bad credentials / network errors.
    func signUp(email: String, password: String, displayName: String) async throws -> Bool {
        guard let backend else { return false }
        return try await backend.auth.signUp(email: email, password: password, displayName: displayName)
    }

    func signIn(email: String, password: String) async throws {
        try await backend?.auth.signIn(email: email, password: password)
    }

    func signOut() async {
        do {
            try await backend?.auth.signOut()
        } catch {
            // Even if the server call fails, forget the session locally.
            didSignOut()
        }
    }

    // MARK: - Loading

    /// Loads everything the main screens need. `async let` starts all four
    /// requests at once and then waits for them together.
    func loadAll() async {
        guard let backend, authStatus == .signedIn else { return }
        if restaurants.isEmpty { loadState = .loading }
        do {
            async let restaurantRows = backend.restaurants.fetchAll()
            async let dishRows = backend.dishes.fetchAll()
            async let mine = backend.reviews.fetch(userID: currentUserID)
            async let me = backend.profiles.fetch(id: currentUserID)

            let (fetchedRestaurants, dishes, reviews, fetchedProfile) =
                try await (restaurantRows, dishRows, mine, me)

            // Keep any reviews already loaded for open dish screens.
            let loadedReviews = Dictionary(
                restaurants.flatMap(\.dishes).map { ($0.id, $0.reviews) },
                uniquingKeysWith: { first, _ in first })
            let dishesByRestaurant = Dictionary(grouping: dishes, by: \.restaurantID)

            restaurants = fetchedRestaurants.map { restaurant in
                var copy = restaurant
                copy.dishes = (dishesByRestaurant[restaurant.dbID ?? ""] ?? []).map { dish in
                    var dish = dish
                    dish.reviews = loadedReviews[dish.id] ?? []
                    return dish
                }
                return copy
            }
            myReviews = reviews
            profile = fetchedProfile
            loadState = .loaded
        } catch is CancellationError {
            // The view went away mid-request; nothing to report.
        } catch {
            if restaurants.isEmpty {
                loadState = .failed(friendlyMessage(for: error))
            } else {
                alertMessage = friendlyMessage(for: error)
            }
        }
    }

    /// Fetches one dish's reviews (and its fresh average) from the server.
    func loadReviews(forDish dishID: String) async {
        guard let backend else { return }
        loadingReviewsFor.insert(dishID)
        defer { loadingReviewsFor.remove(dishID) }
        do {
            async let dishRow = backend.dishes.fetch(id: dishID)
            async let reviews = backend.reviews.fetch(dishID: dishID)
            var fresh = try await dishRow
            fresh.reviews = try await reviews
            replaceDish(fresh)
        } catch is CancellationError {
        } catch {
            alertMessage = friendlyMessage(for: error)
        }
    }

    /// Puts an updated dish back into its restaurant (or adds it).
    private func replaceDish(_ dish: Dish) {
        guard let r = restaurants.firstIndex(where: { $0.dbID == dish.restaurantID }) else { return }
        // Mutating through the array index changes the stored value.
        // (A `for restaurant in ...` loop would only change a copy, because
        // structs are value types.)
        if let d = restaurants[r].dishes.firstIndex(where: { $0.id == dish.id }) {
            restaurants[r].dishes[d] = dish
        } else {
            restaurants[r].dishes.append(dish)
        }
    }

    private func removeDish(id: String) {
        for r in restaurants.indices {
            restaurants[r].dishes.removeAll { $0.id == id }
        }
        myReviews.removeAll { $0.dishID == id }
    }

    private func reloadMyReviews() async throws {
        guard let backend else { return }
        myReviews = try await backend.reviews.fetch(userID: currentUserID)
    }

    // MARK: - Dishes (create / update / delete)

    /// Adds a dish and returns its id. Throws so the form can show the error.
    ///
    /// `restaurantID` is the Apple Maps id. If this is the place's first dish,
    /// the place is saved to the `restaurants` table first.
    @discardableResult
    func addDish(restaurantID: String, name: String, details: String, price: Double?) async throws -> String {
        guard let backend else { throw AppError.notConfigured }
        guard let place = restaurant(id: restaurantID) else { throw AppError.restaurantNotFound }
        let dbID: String
        if let existing = place.dbID {
            dbID = existing
        } else {
            var saved = try await backend.restaurants.save(place)
            saved.dishes = []
            restaurants.append(saved)
            guard let newID = saved.dbID else { throw AppError.restaurantNotFound }
            dbID = newID
        }
        let id = try await backend.dishes.create(
            DishDraft(restaurantID: dbID, name: name, description: details, price: price))
        replaceDish(try await backend.dishes.fetch(id: id))
        return id
    }

    func updateDish(id: String, name: String, details: String, price: Double?) async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.dishes.update(
            id: id, with: DishDraft.Update(name: name, description: details, price: price))
        var fresh = try await backend.dishes.fetch(id: id)
        fresh.reviews = dish(id: id)?.reviews ?? []
        replaceDish(fresh)
    }

    func deleteDish(id: String) async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.dishes.delete(id: id)
        removeDish(id: id)
        // Leave any screen that was showing the deleted dish.
        explorePath.removeAll { $0 == .dish(id) }
        myReviewsPath.removeAll { $0 == .dish(id) }
        if selectedDishID == id { selectedDishID = nil }
        if selectedReviewDishID == id { selectedReviewDishID = nil }
    }

    /// Near-duplicate names at this restaurant, for the "Did you mean…?"
    /// prompt. Empty if the restaurant isn't saved yet (it has no dishes).
    func similarDishes(restaurantID: String, name: String) async throws -> [SimilarDish] {
        guard let backend, let dbID = restaurant(id: restaurantID)?.dbID else { return [] }
        return try await backend.dishes.similar(restaurantID: dbID, name: name)
    }

    // MARK: - Reports

    /// Reports a dish. After 3 reports the database hides it from everyone
    /// but its creator, so reload to drop it if that just happened.
    func reportDish(id: String, reason: ReportReason) async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.reports.report(ReportDraft(dishID: id, reviewID: nil, reason: reason))
        await loadAll()
    }

    func reportReview(id: String, dishID: String, reason: ReportReason) async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.reports.report(ReportDraft(dishID: nil, reviewID: id, reason: reason))
        await loadReviews(forDish: dishID)
    }

    // MARK: - Reviews (create / update / delete)

    /// Adds a review, or updates the user's existing one — a user has at
    /// most one review per dish (a unique constraint in the database).
    func saveReview(dishID: String, rating: Int, text: String) async throws {
        guard let backend else { throw AppError.notConfigured }
        if let existing = myReview(forDish: dishID) {
            try await backend.reviews.update(id: existing.id, rating: rating, comment: text)
        } else {
            try await backend.reviews.create(ReviewDraft(dishID: dishID, rating: rating, comment: text))
        }
        // Re-read the dish from the dish_ratings view so the new average
        // comes from Postgres, not from a number we computed ourselves.
        try await reloadMyReviews()
        await loadReviews(forDish: dishID)
    }

    func deleteReview(dishID: String) async throws {
        guard let backend, let existing = myReview(forDish: dishID) else { return }
        try await backend.reviews.delete(id: existing.id)
        try await reloadMyReviews()
        await loadReviews(forDish: dishID)
    }

    // MARK: - Profile (update / delete)

    func updateDisplayName(_ name: String) async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.profiles.updateDisplayName(id: currentUserID, to: name)
        profile = try await backend.profiles.fetch(id: currentUserID)
        // Reviewer names are nested in review rows; refresh mine.
        try await reloadMyReviews()
    }

    /// Deletes the account on the server (Edge Function), then signs out.
    func deleteAccount() async throws {
        guard let backend else { throw AppError.notConfigured }
        try await backend.profiles.deleteAccount()
        // The user no longer exists, so the server sign-out may fail;
        // signOut() clears the local session either way.
        await signOut()
        didSignOut()
    }
}

enum AppError: LocalizedError {
    case notConfigured
    case restaurantNotFound
    var errorDescription: String? {
        switch self {
        case .notConfigured:
            "The app isn't connected to Supabase. Add Secrets.plist (see README)."
        case .restaurantNotFound:
            "That restaurant couldn't be found. Go back and try again."
        }
    }
}

// MARK: - Previews

extension AppState {
    /// A signed-in instance filled with mock data, for `#Preview` blocks.
    /// It has no backend, so nothing is sent anywhere.
    static var preview: AppState {
        let state = AppState(backend: nil)
        state.authStatus = .signedIn
        state.currentUserID = MockData.currentUserID
        state.email = "alex@example.com"
        state.profile = MockData.profile
        state.restaurants = MockData.restaurants
        state.myReviews = MockData.restaurants
            .flatMap(\.dishes).flatMap(\.reviews)
            .filter { $0.userID == MockData.currentUserID }
        state.loadState = .loaded
        return state
    }
}
