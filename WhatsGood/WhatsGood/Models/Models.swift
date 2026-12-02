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
    /// Bayesian average from Postgres: the dish's ratings blended with 3
    /// "virtual" reviews at the overall average, so one review can't put a
    /// dish on top. Used for ranking; the plain average is what's shown.
    var weightedRating: Double? = nil
    /// True once someone other than the creator has reviewed it.
    var confirmed: Bool = true
    var createdAt: Date

    /// Loaded separately when the dish screen opens.
    var reviews: [Review] = []

    var averageRating: Double { avgRating ?? 0 }

    /// Dishes need this many reviews before they get a rank number.
    static let reviewsToRank = 3
    var isRanked: Bool { reviewCount >= Self.reviewsToRank }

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
        case weightedRating = "weighted_rating"
        case confirmed
        case createdAt = "created_at"
    }
}

/// A real place from Apple Maps. It may or may not be saved in our
/// `restaurants` table yet: a row is created the first time someone adds a
/// dish there (see `AppState.addDish`).
struct Restaurant: Decodable, Identifiable, Hashable {
    /// The Apple Maps place identifier (`apple_place_id` in the database).
    /// Stable across launches, so it works as the app-wide id.
    let id: String
    /// Our database's uuid for this place, or `nil` if nobody has added a
    /// dish here yet. Dishes point at this (`dishes.restaurant_id`).
    var dbID: String?
    var name: String
    var address: String
    /// A label like "Restaurant" or "Café" (Apple Maps has no cuisine field).
    var cuisine: String
    /// 1...4, shown as "$".."$$$$". Apple Maps doesn't provide it, so usually nil.
    var priceLevel: Int?
    var latitude: Double
    var longitude: Double

    /// Miles from the user. Not in the database: AppState fills it in from
    /// CoreLocation (or BYU campus if location is off).
    var distanceMiles: Double = 0
    /// Not in the restaurants table: AppState attaches dishes after loading.
    var dishes: [Dish] = []

    enum CodingKeys: String, CodingKey {
        case name, address, cuisine, latitude, longitude
        case id = "apple_place_id"
        case dbID = "id"
        case priceLevel = "price_level"
    }

    var priceText: String { priceLevel.map { String(repeating: "$", count: $0) } ?? "" }

    /// "Café · $$", or just "Café" when there's no price level.
    var subtitle: String {
        [cuisine, priceText].filter { !$0.isEmpty }.joined(separator: " · ")
    }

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
                      || c.contains("brunch") || c.contains("coffee"): "cup.and.saucer.fill"
        case let c where c.contains("dessert") || c.contains("bakery"): "birthday.cake.fill"
        case let c where c.contains("brewery") || c.contains("winery"): "wineglass.fill"
        case let c where c.contains("indian") || c.contains("mediterranean")
                      || c.contains("middle eastern"): "leaf.fill"
        default: "fork.knife"
        }
    }

    /// Ranked dishes (3+ reviews) first, best weighted rating on top; then
    /// newer dishes, most-reviewed first.
    var dishesByRating: [Dish] {
        dishes.sorted { a, b in
            if a.isRanked != b.isRanked { return a.isRanked }
            if a.isRanked {
                let wa = a.weightedRating ?? a.averageRating, wb = b.weightedRating ?? b.averageRating
                if wa != wb { return wa > wb }
            } else if a.reviewCount != b.reviewCount {
                return a.reviewCount > b.reviewCount
            }
            if a.averageRating != b.averageRating { return a.averageRating > b.averageRating }
            return a.name < b.name
        }
    }

    /// Best-ranked dish (needs 3+ reviews, so one review can't make it "Top").
    var topDish: Dish? { dishesByRating.first { $0.isRanked } }
}

// MARK: - Write payloads
//
// `Encodable` structs sent with insert/update. Only the columns the app is
// allowed to write (see the column grants in the migration) are included.

/// Saves an Apple Maps place as a restaurant row (first dish added there).
struct RestaurantDraft: Encodable {
    let applePlaceID: String
    let name: String
    let address: String
    let cuisine: String
    let latitude: Double
    let longitude: Double

    init(_ restaurant: Restaurant) {
        applePlaceID = restaurant.id
        name = restaurant.name
        address = restaurant.address
        cuisine = restaurant.cuisine
        latitude = restaurant.latitude
        longitude = restaurant.longitude
    }

    enum CodingKeys: String, CodingKey {
        case name, address, cuisine, latitude, longitude
        case applePlaceID = "apple_place_id"
    }
}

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

/// Why something was reported. Raw values match the database check.
enum ReportReason: String, CaseIterable, Identifiable, Encodable {
    case spam, offensive, fake, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .spam: "Spam or advertising"
        case .offensive: "Offensive"
        case .fake: "Not a real dish / fake review"
        case .other: "Something else"
        }
    }
}

/// A new report about exactly one dish or one review.
struct ReportDraft: Encodable {
    var dishID: String?
    var reviewID: String?
    var reason: ReportReason

    enum CodingKeys: String, CodingKey {
        case reason
        case dishID = "dish_id"
        case reviewID = "review_id"
    }
}

/// A row from the `similar_dishes` database function.
struct SimilarDish: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let similarity: Double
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
