import Foundation

// MARK: - Models
//
// Plain value types (structs) that mirror the database tables.
//
// `Decodable` lets supabase-swift turn the JSON rows it gets back into these
// structs. Postgres uses snake_case column names (`restaurant_id`) while Swift
// uses camelCase (`restaurantID`), so each model has a `CodingKeys` enum that
// maps one to the other. Properties that are *not* listed in CodingKeys (like
// `Restaurant.dishes`) aren't in the JSON; they need a default value and the
// app fills them in after loading.
//
// `Identifiable` (an `id` property) lets List/ForEach tell rows apart.
// IDs are the UUID strings Postgres generates.

struct Profile: Decodable, Identifiable, Hashable {
    let id: String
    var displayName: String
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case createdAt = "created_at"
    }
}

struct Review: Decodable, Identifiable, Hashable {
    let id: String
    let dishID: String
    let userID: String
    /// Whole stars, 1...5 (see GLOSSARY.md: "Rating").
    var rating: Int
    var text: String
    var createdAt: Date
    var updatedAt: Date
    /// The reviewer's profile, nested in the row by the
    /// `author:profiles(display_name)` select in ReviewService.
    var author: Author?

    struct Author: Decodable, Hashable {
        let displayName: String
        enum CodingKeys: String, CodingKey { case displayName = "display_name" }
    }

    var authorName: String { author?.displayName ?? "Someone" }
    /// The date shown on the row: when it was last written or edited.
    var date: Date { updatedAt }

    enum CodingKeys: String, CodingKey {
        case id, rating, author
        case dishID = "dish_id"
        case userID = "user_id"
        case text = "comment"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// One row of the `dish_ratings` view: a dish plus its average and count.
struct Dish: Decodable, Identifiable, Hashable {
    let id: String
    let restaurantID: String
    /// The user who added it. `nil` for sample dishes, or if the creator
    /// deleted their account.
    let createdBy: String?
    var name: String
    var details: String
    var price: Double?
    /// Computed by Postgres. `nil` when there are no reviews yet.
    var avgRating: Double?
    var reviewCount: Int
    var createdAt: Date

    /// Loaded separately when the dish screen opens.
    var reviews: [Review] = []

    var averageRating: Double { avgRating ?? 0 }

    var formattedPrice: String {
        price?.formatted(.currency(code: "USD")) ?? ""
    }

    enum CodingKeys: String, CodingKey {
        case id, name, price
        case restaurantID = "restaurant_id"
        case createdBy = "created_by"
        case details = "description"
        case avgRating = "avg_rating"
        case reviewCount = "review_count"
        case createdAt = "created_at"
    }
}

struct Restaurant: Decodable, Identifiable, Hashable {
    let id: String
    var name: String
    var address: String
    var cuisine: String
    /// 1...4, shown as "$".."$$$$".
    var priceLevel: Int
    var latitude: Double
    var longitude: Double

    /// Miles from the user. Not in the database: AppState fills it in from
    /// CoreLocation (or BYU campus if location is off).
    var distanceMiles: Double = 0
    /// Not in the restaurants table: AppState attaches dishes after loading.
    var dishes: [Dish] = []

    enum CodingKeys: String, CodingKey {
        case id, name, address, cuisine, latitude, longitude
        case priceLevel = "price_level"
    }

    var priceText: String { String(repeating: "$", count: priceLevel) }

    var distanceText: String {
        distanceMiles.formatted(.number.precision(.fractionLength(1))) + " mi"
    }

    /// The database has no icon column, so pick an SF Symbol from the cuisine.
    var symbol: String {
        switch cuisine.lowercased() {
        case let c where c.contains("pizza") || c.contains("italian"): "flame.fill"
        case let c where c.contains("ramen") || c.contains("pho") || c.contains("vietnamese")
                      || c.contains("korean") || c.contains("chinese") || c.contains("thai"):
            "takeoutbag.and.cup.and.straw.fill"
        case let c where c.contains("sushi") || c.contains("seafood"): "fish.fill"
        case let c where c.contains("café") || c.contains("cafe") || c.contains("breakfast")
                      || c.contains("brunch"): "cup.and.saucer.fill"
        case let c where c.contains("dessert"): "birthday.cake.fill"
        case let c where c.contains("indian") || c.contains("mediterranean")
                      || c.contains("middle eastern"): "leaf.fill"
        default: "fork.knife"
        }
    }

    /// Dishes ordered best-first; dishes with no reviews go last.
    var dishesByRating: [Dish] {
        dishes.sorted {
            if $0.averageRating != $1.averageRating {
                return $0.averageRating > $1.averageRating
            }
            if $0.reviewCount != $1.reviewCount {
                return $0.reviewCount > $1.reviewCount
            }
            return $0.name < $1.name
        }
    }

    /// Best-rated dish, but only once something has actually been reviewed.
    var topDish: Dish? { dishesByRating.first { $0.reviewCount > 0 } }
}

// MARK: - Write payloads
//
// `Encodable` structs sent with insert/update. Only the columns the app is
// allowed to write (see the column grants in the migration) are included.

/// A new dish. `created_by` is not sent: the database fills it in.
struct DishDraft: Encodable {
    let restaurantID: String
    var name: String
    var description: String
    var price: Double?

    enum CodingKeys: String, CodingKey {
        case name, description, price
        case restaurantID = "restaurant_id"
    }

    /// The editable fields of an existing dish.
    struct Update: Encodable {
        var name: String
        var description: String
        var price: Double?

        enum CodingKeys: String, CodingKey { case name, description, price }

        /// Written by hand so a `nil` price is sent as JSON `null` (clearing
        /// it). The synthesized version would leave the key out instead.
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(name, forKey: .name)
            try container.encode(description, forKey: .description)
            try container.encode(price, forKey: .price)
        }
    }
}

struct ReviewDraft: Encodable {
    let dishID: String
    var rating: Int
    var comment: String

    enum CodingKeys: String, CodingKey {
        case rating, comment
        case dishID = "dish_id"
    }

    struct Update: Encodable {
        var rating: Int
        var comment: String
    }
}

struct ProfileUpdate: Encodable {
    var displayName: String
    enum CodingKeys: String, CodingKey { case displayName = "display_name" }
}

// MARK: - UI helpers

/// The options in the distance Picker. `CaseIterable` gives us `allCases`
/// so the Picker can loop over them with `ForEach`.
enum DistanceFilter: Double, CaseIterable, Identifiable {
    case one = 1, five = 5, ten = 10, twentyFive = 25

    var id: Double { rawValue }
    var label: String { "\(Int(rawValue)) mi" }
}
