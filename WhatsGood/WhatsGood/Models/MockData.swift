import Foundation

/// Fake data for SwiftUI `#Preview` blocks only. The running app loads
/// everything from Supabase; nothing here is used at runtime.
enum MockData {

    static let currentUserID = "u1"

    static let profile = Profile(id: currentUserID, displayName: "Alex Rivera", createdAt: daysAgo(210))

    private static let names = ["u1": "Alex Rivera", "u2": "Priya Shah", "u3": "Marcus Lee",
                                "u4": "Sofia Romero", "u5": "Jordan Kim"]

    static let restaurants: [Restaurant] = [
        restaurant("r1", "Cougar Corner Tacos", "Mexican", "1230 N University Ave", 40.2475, -111.6580, 1, [
            dish("d1", "Birria Tacos", "Three slow-braised beef tacos with consommé.", 11.50, [5, 5, 4, 5]),
            dish("d2", "Elote", "Grilled street corn, cotija, chile-lime crema.", 4.50, [4, 5, 4]),
            dish("d3", "Horchata", "Cinnamon rice milk.", nil, []),
        ]),
        restaurant("r2", "Y Mountain Ramen", "Ramen", "445 E 800 N", 40.2445, -111.6490, 2, [
            dish("d6", "Tonkotsu Ramen", "18-hour pork broth, chashu, soft egg.", 14.00, [5, 5, 5, 4]),
            dish("d7", "Pork Gyoza", "Six pan-fried dumplings.", 7.00, [4, 3, 4]),
        ]),
        restaurant("r3", "Timp Stone Pizza", "Pizza", "880 E 300 S", 40.2290, -111.6440, 2, [
            dish("d10", "Margherita", "San Marzano, fresh mozzarella, basil.", 13.00, [4, 4, 5, 3]),
        ]),
    ]

    // MARK: - Builders

    private static func restaurant(_ id: String, _ name: String, _ cuisine: String, _ address: String,
                                   _ lat: Double, _ lon: Double, _ price: Int,
                                   _ dishes: [(String) -> Dish]) -> Restaurant {
        Restaurant(id: "place-\(id)", dbID: id, name: name, address: address, cuisine: cuisine, priceLevel: price,
                   latitude: lat, longitude: lon, dishes: dishes.map { $0(id) })
    }

    /// Returns a closure so `restaurant(...)` can fill in the restaurant id.
    /// Reviews rotate through the users so each user reviews a dish once.
    private static func dish(_ id: String, _ name: String, _ details: String,
                             _ price: Double?, _ ratings: [Int]) -> (String) -> Dish {
        { restaurantID in
            let seed = Int(id.dropFirst()) ?? 0
            let userIDs = names.keys.sorted()
            let reviews = ratings.enumerated().map { index, rating in
                let userID = userIDs[(seed + index) % userIDs.count]
                let date = daysAgo(3 + (seed * 7 + index * 11) % 90)
                return Review(id: "\(id)-r\(index)", dishID: id, userID: userID, rating: rating,
                              text: rating >= 4 ? "Really good — would order again." : "Fine, not amazing.",
                              createdAt: date, updatedAt: date,
                              author: .init(displayName: names[userID] ?? "Someone"))
            }
            let average = ratings.isEmpty ? nil : Double(ratings.reduce(0, +)) / Double(ratings.count)
            return Dish(id: id, restaurantID: restaurantID, createdBy: seed == 1 ? currentUserID : nil,
                        name: name, details: details, price: price, avgRating: average,
                        reviewCount: ratings.count, createdAt: daysAgo(100), reviews: reviews)
        }
    }

    static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
    }
}
