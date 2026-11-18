import Foundation

// MARK: - Models
//
// These are plain value types (structs). Each one conforms to `Identifiable`,
// which just means it has an `id` property. SwiftUI's `List` and `ForEach`
// use that id to tell rows apart, so it can animate inserts/edits correctly
// without us passing `id: \.something` everywhere.
//
// `Hashable` lets a value be used in a `Set`, as a dictionary key, or as a
// NavigationLink value. IDs are Strings (not UUIDs) so the mock data is
// predictable and launch arguments can point at a specific record.

struct User: Identifiable, Hashable {
    let id: String
    var displayName: String
    var email: String
    var joined: Date
    /// SF Symbol shown as the avatar (no real photos in this prototype).
    var avatarSymbol: String = "person.crop.circle.fill"
}

struct Review: Identifiable, Hashable {
    let id: String
    let dishID: String
    let userID: String
    /// Whole stars, 1...5 (see GLOSSARY.md: "Rating").
    var rating: Int
    var text: String
    var date: Date
}

struct Dish: Identifiable, Hashable {
    let id: String
    let restaurantID: String
    var name: String
    var details: String
    var price: Double
    var reviews: [Review]

    /// The heart of the app: what diners think of *this dish*.
    /// A computed property is recalculated every time it is read, so it can
    /// never get out of sync with `reviews` (no need to store it separately).
    var averageRating: Double {
        guard !reviews.isEmpty else { return 0 }
        let total = reviews.reduce(0) { $0 + $1.rating }
        return Double(total) / Double(reviews.count)
    }

    var reviewCount: Int { reviews.count }

    var formattedPrice: String {
        price.formatted(.currency(code: "USD"))
    }
}

struct Restaurant: Identifiable, Hashable {
    let id: String
    var name: String
    var cuisine: String
    var address: String
    /// Fake "distance from you" in miles. A real app would compute this with
    /// CoreLocation; the prototype just stores a number so the filter works.
    var distanceMiles: Double
    /// 1...4, shown as "$".."$$$$".
    var priceLevel: Int
    var symbol: String
    var dishes: [Dish]

    var priceText: String { String(repeating: "$", count: priceLevel) }

    var distanceText: String {
        distanceMiles.formatted(.number.precision(.fractionLength(1))) + " mi"
    }

    /// Dishes ordered best-first, which is what a hungry user wants to see.
    var dishesByRating: [Dish] {
        dishes.sorted {
            if $0.averageRating != $1.averageRating {
                return $0.averageRating > $1.averageRating
            }
            return $0.reviewCount > $1.reviewCount
        }
    }

    var topDish: Dish? { dishesByRating.first }
}

/// The options in the distance Picker. `CaseIterable` gives us `allCases`
/// so the Picker can loop over them with `ForEach`.
enum DistanceFilter: Double, CaseIterable, Identifiable {
    case one = 1, five = 5, ten = 10, twentyFive = 25

    var id: Double { rawValue }
    var label: String { "\(Int(rawValue)) mi" }
}
