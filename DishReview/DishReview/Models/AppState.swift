import Foundation
import Observation

// MARK: - Navigation types

/// A destination you can push onto a `NavigationStack` (iPhone).
/// Storing the *id* (not the whole struct) means the destination screen
/// always looks up the latest data, so edits show up immediately.
enum Route: Hashable {
    case restaurant(String)
    case dish(String)
}

/// The iPhone tabs.
enum AppTab: Hashable {
    case explore, myReviews, profile
}

/// What's selected in the iPad sidebar (first column of the split view).
enum SidebarItem: Hashable {
    case restaurant(String)
    case myReviews
    case profile
}

/// Which dish the Add/Edit Review sheet is for. `.sheet(item:)` needs an
/// `Identifiable` value: when it's non-nil the sheet shows, when it goes
/// back to nil the sheet closes.
struct ReviewTarget: Identifiable, Hashable {
    let dishID: String
    var id: String { dishID }
}

// MARK: - AppState

/// The single source of truth for the whole prototype.
///
/// `@Observable` (iOS 17+, the Observation framework) makes SwiftUI watch
/// this class automatically. Any view that *reads* a property in its `body`
/// re-renders when that property changes — and only those views. No
/// `@Published` or `ObservableObject` boilerplate is needed.
///
/// It's created once in `DishReviewApp` and handed down with
/// `.environment(appState)`. Any view can grab it with
/// `@Environment(AppState.self) private var appState`.
@Observable
final class AppState {

    // Data (mock, in-memory only)
    var users: [User]
    var restaurants: [Restaurant]

    // Fake auth: no server — signing in just flips this flag.
    var isSignedIn: Bool
    var currentUserID: String
    /// Only used to open the auth screen on "Sign Up" for screenshots.
    var startOnSignUp = false

    // Explore filters (shared by iPhone list and iPad sidebar)
    var searchText = ""
    var maxDistance: DistanceFilter = .twentyFive

    // iPhone navigation
    var selectedTab: AppTab = .explore
    var explorePath: [Route] = []
    var myReviewsPath: [Route] = []

    // iPad navigation
    var sidebarSelection: SidebarItem?
    var selectedDishID: String?

    // Sheet
    var reviewTarget: ReviewTarget?

    init(users: [User] = MockData.users,
         restaurants: [Restaurant] = MockData.restaurants,
         isSignedIn: Bool = true) {
        self.users = users
        self.restaurants = restaurants
        self.isSignedIn = isSignedIn
        self.currentUserID = MockData.currentUserID
    }

    // MARK: Lookups

    var currentUser: User? { users.first { $0.id == currentUserID } }

    func user(id: String) -> User? { users.first { $0.id == id } }

    func restaurant(id: String) -> Restaurant? { restaurants.first { $0.id == id } }

    func dish(id: String) -> Dish? {
        for restaurant in restaurants {
            if let dish = restaurant.dishes.first(where: { $0.id == id }) { return dish }
        }
        return nil
    }

    /// Restaurants that match the search text and are within the distance
    /// filter, nearest first.
    var filteredRestaurants: [Restaurant] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return restaurants
            .filter { $0.distanceMiles <= maxDistance.rawValue }
            .filter { restaurant in
                query.isEmpty
                || restaurant.name.localizedCaseInsensitiveContains(query)
                || restaurant.cuisine.localizedCaseInsensitiveContains(query)
                || restaurant.dishes.contains { $0.name.localizedCaseInsensitiveContains(query) }
            }
            .sorted { $0.distanceMiles < $1.distanceMiles }
    }

    /// Every review written by the signed-in user, newest first.
    var myReviews: [Review] {
        restaurants
            .flatMap { $0.dishes }
            .flatMap { $0.reviews }
            .filter { $0.userID == currentUserID }
            .sorted { $0.date > $1.date }
    }

    func myReview(forDish dishID: String) -> Review? {
        dish(id: dishID)?.reviews.first { $0.userID == currentUserID }
    }

    // MARK: Actions (in-memory only)

    /// Fake sign in / sign up. Any non-empty email works.
    func signIn(email: String, displayName: String? = nil) {
        if var me = currentUser {
            me.email = email
            if let displayName, !displayName.isEmpty { me.displayName = displayName }
            if let index = users.firstIndex(where: { $0.id == me.id }) { users[index] = me }
        }
        isSignedIn = true
    }

    func signOut() {
        isSignedIn = false
        explorePath = []
        myReviewsPath = []
        selectedTab = .explore
        sidebarSelection = nil
        selectedDishID = nil
    }

    /// Adds a review, or replaces the user's existing one — a user has at
    /// most one review per dish.
    func saveReview(dishID: String, rating: Int, text: String) {
        for r in restaurants.indices {
            guard let d = restaurants[r].dishes.firstIndex(where: { $0.id == dishID }) else { continue }
            // Mutating through the array indices changes the real stored
            // value. (A `for dish in ...` loop would only change a copy,
            // because structs are value types.)
            var reviews = restaurants[r].dishes[d].reviews
            if let existing = reviews.firstIndex(where: { $0.userID == currentUserID }) {
                reviews[existing].rating = rating
                reviews[existing].text = text
                reviews[existing].date = .now
            } else {
                reviews.append(Review(id: UUID().uuidString, dishID: dishID, userID: currentUserID,
                                      rating: rating, text: text, date: .now))
            }
            restaurants[r].dishes[d].reviews = reviews
            return
        }
    }

    func deleteReview(dishID: String) {
        for r in restaurants.indices {
            guard let d = restaurants[r].dishes.firstIndex(where: { $0.id == dishID }) else { continue }
            restaurants[r].dishes[d].reviews.removeAll { $0.userID == currentUserID }
            return
        }
    }
}

// MARK: - Screenshot seeding

extension AppState {

    /// Puts the app on a specific screen at launch, so every screen can be
    /// captured with `xcrun simctl io booted screenshot`.
    ///
    /// Launch arguments of the form `-key value` show up in UserDefaults:
    ///   xcrun simctl launch booted edu.is543.DishReview -screen dish
    /// Screens: signin, signup, explore, filter, search, restaurant, dish,
    ///          addreview, editreview, myreviews, profile
    func applyLaunchArguments(_ defaults: UserDefaults = .standard) {
        guard let screen = defaults.string(forKey: "screen") else { return }

        // Records used by the screenshots: r1/d1 has no review by the
        // current user (Add), r2/d6 already has one (Edit).
        let restaurantID = defaults.string(forKey: "restaurant") ?? "r2"
        let dishID = defaults.string(forKey: "dish") ?? "d6"

        switch screen {
        case "signin", "signup":
            isSignedIn = false
            startOnSignUp = (screen == "signup")
        case "explore":
            sidebarSelection = .restaurant("r1")
        case "filter":
            maxDistance = .five
            sidebarSelection = .restaurant("r3")
        case "search":
            searchText = defaults.string(forKey: "query") ?? "ramen"
            sidebarSelection = .restaurant("r2")
        case "restaurant":
            explorePath = [.restaurant(restaurantID)]
            sidebarSelection = .restaurant(restaurantID)
        case "dish":
            explorePath = [.restaurant(restaurantID), .dish(dishID)]
            sidebarSelection = .restaurant(restaurantID)
            selectedDishID = dishID
        case "addreview":
            explorePath = [.restaurant("r1"), .dish("d1")]
            sidebarSelection = .restaurant("r1")
            selectedDishID = "d1"
            reviewTarget = ReviewTarget(dishID: "d1")
        case "editreview":
            explorePath = [.restaurant(restaurantID), .dish(dishID)]
            sidebarSelection = .restaurant(restaurantID)
            selectedDishID = dishID
            reviewTarget = ReviewTarget(dishID: dishID)
        case "myreviews":
            selectedTab = .myReviews
            sidebarSelection = .myReviews
            selectedDishID = myReviews.first?.dishID
        case "profile":
            selectedTab = .profile
            sidebarSelection = .profile
        default:
            break
        }
    }

    /// A ready-made instance for `#Preview` blocks.
    static var preview: AppState { AppState() }
}
