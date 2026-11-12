import Foundation

// One struct per database table. No Supabase calls yet.
//
// Swift notes (vs C# / JavaScript):
// - `struct` is a value type: assigning it makes a copy (like a C# struct, unlike a JS object).
// - `let` = constant (C# readonly / JS const). `var` = can change.
// - `String?` is an Optional: it holds a String or nil. Like C#'s `string?`, but the
//   compiler forces you to handle nil before using the value.
// - `: Codable, Identifiable, Hashable` are protocols (C# interfaces).
//   Codable = can convert to/from JSON. Identifiable = has an `id` (SwiftUI lists need it).
//   Hashable = can be used as a navigation value. Swift writes the code for all three.

struct Profile: Codable, Identifiable, Hashable {
    let id: UUID
    var displayName: String

    // CodingKeys maps Swift's camelCase names to the database's snake_case columns.
    // A case with no "= ..." uses the same name in both.
    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
    }
}

struct Restaurant: Codable, Identifiable, Hashable {
    let id: UUID
    let applePlaceId: String   // links our row to the MapKit place
    let name: String
    let address: String?
    let latitude: Double
    let longitude: Double

    enum CodingKeys: String, CodingKey {
        case id, name, address, latitude, longitude
        case applePlaceId = "apple_place_id"
    }
}

struct Dish: Codable, Identifiable, Hashable {
    let id: UUID
    let restaurantId: UUID
    let createdBy: UUID?       // nil = the creator deleted their account
    var name: String
    var description: String?
    var price: Decimal?        // Decimal, not Double, so money doesn't get rounding errors
    // The three rating fields are computed by the server. The app only reads them.
    let ratingSum: Int
    let ratingCount: Int
    let ratingAvg: Double?     // nil = no reviews yet

    enum CodingKeys: String, CodingKey {
        case id, name, description, price
        case restaurantId = "restaurant_id"
        case createdBy = "created_by"
        case ratingSum = "rating_sum"
        case ratingCount = "rating_count"
        case ratingAvg = "rating_avg"
    }

    // A computed property: no stored value, runs each time it's read (like a C# getter).
    var ratingLabel: String {
        // `if let` unwraps the Optional: the block runs only when ratingAvg isn't nil.
        if let ratingAvg {
            return "★ \(ratingAvg.formatted(.number.precision(.fractionLength(1)))) (\(ratingCount))"
        }
        return "No reviews yet"
    }
}

struct Review: Codable, Identifiable, Hashable {
    let id: UUID
    let dishId: UUID
    let userId: UUID
    var rating: Int            // 1 to 5
    var comment: String?

    enum CodingKeys: String, CodingKey {
        case id, rating, comment
        case dishId = "dish_id"
        case userId = "user_id"
    }
}

struct DishPhoto: Codable, Identifiable, Hashable {
    let dishId: UUID           // one photo per dish, so the dish id is also the photo's id
    let uploadedBy: UUID
    let storagePath: String

    var id: UUID { dishId }

    enum CodingKeys: String, CodingKey {
        case dishId = "dish_id"
        case uploadedBy = "uploaded_by"
        case storagePath = "storage_path"
    }
}
