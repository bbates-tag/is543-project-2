import Foundation

// Placeholder data so the screens have something to show. Replaced by Supabase later.
//
// An `enum` with no cases can't be created, so it works as a namespace
// (like a C# static class). `static let` = one shared constant.
enum SampleData {
    static let me = Profile(id: UUID(), displayName: "Brady")
    static let someoneElse = Profile(id: UUID(), displayName: "Alex")
    static let profiles = [me, someoneElse]

    static let restaurants = [
        Restaurant(id: UUID(), applePlaceId: "sample-1", name: "Thai Garden",
                   address: "100 N University Ave, Provo, UT", latitude: 40.2350, longitude: -111.6585),
        Restaurant(id: UUID(), applePlaceId: "sample-2", name: "Luigi's Pizza",
                   address: "250 W Center St, Provo, UT", latitude: 40.2338, longitude: -111.6630),
        Restaurant(id: UUID(), applePlaceId: "sample-3", name: "Taco Stand",
                   address: "45 E 300 S, Provo, UT", latitude: 40.2301, longitude: -111.6570),
    ]

    static let dishes = [
        Dish(id: UUID(), restaurantId: restaurants[0].id, createdBy: me.id, name: "Pad Thai",
             description: "Rice noodles, peanuts, lime", price: 13.50,
             ratingSum: 9, ratingCount: 2, ratingAvg: 4.5),
        Dish(id: UUID(), restaurantId: restaurants[0].id, createdBy: someoneElse.id, name: "Green Curry",
             description: nil, price: 14.00, ratingSum: 3, ratingCount: 1, ratingAvg: 3.0),
        Dish(id: UUID(), restaurantId: restaurants[0].id, createdBy: me.id, name: "Mango Sticky Rice",
             description: nil, price: nil, ratingSum: 0, ratingCount: 0, ratingAvg: nil),
        Dish(id: UUID(), restaurantId: restaurants[1].id, createdBy: someoneElse.id, name: "Margherita",
             description: "Wood-fired", price: 16.00, ratingSum: 5, ratingCount: 1, ratingAvg: 5.0),
    ]

    static let reviews = [
        Review(id: UUID(), dishId: dishes[0].id, userId: me.id, rating: 5, comment: "Best in town."),
        Review(id: UUID(), dishId: dishes[0].id, userId: someoneElse.id, rating: 4, comment: nil),
        Review(id: UUID(), dishId: dishes[1].id, userId: someoneElse.id, rating: 3, comment: "A bit bland."),
        Review(id: UUID(), dishId: dishes[3].id, userId: me.id, rating: 5, comment: "Perfect crust."),
    ]

    // `for` is an argument label: callers write dishes(for: restaurant).
    // `$0` is the closure's first argument, like `d => ...` in C# / JS.
    static func dishes(for restaurant: Restaurant) -> [Dish] {
        dishes
            .filter { $0.restaurantId == restaurant.id }
            // Best average first; `?? -1` gives unrated dishes a value that sorts last.
            .sorted { ($0.ratingAvg ?? -1) > ($1.ratingAvg ?? -1) }
    }

    static func reviews(for dish: Dish) -> [Review] {
        reviews.filter { $0.dishId == dish.id }
    }

    static func displayName(for userId: UUID) -> String {
        // `first(where:)` returns an Optional; `?.` reads displayName only if a profile was found.
        profiles.first { $0.id == userId }?.displayName ?? "Deleted user"
    }
}
