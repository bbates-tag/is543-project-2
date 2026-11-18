import Foundation

/// Fake data so every screen has something to show. Nothing here is saved:
/// relaunching the app resets it. All names and places are made up.
enum MockData {

    // MARK: Users

    /// The person "signed in" to the prototype.
    static let currentUserID = "u1"

    static let users: [User] = [
        User(id: "u1", displayName: "Alex Rivera", email: "alex@example.com", joined: daysAgo(210)),
        User(id: "u2", displayName: "Priya Shah", email: "priya@example.com", joined: daysAgo(400)),
        User(id: "u3", displayName: "Marcus Lee", email: "marcus@example.com", joined: daysAgo(95)),
        User(id: "u4", displayName: "Sofia Romero", email: "sofia@example.com", joined: daysAgo(320)),
        User(id: "u5", displayName: "Jordan Kim", email: "jordan@example.com", joined: daysAgo(60)),
        User(id: "u6", displayName: "Hannah Olsen", email: "hannah@example.com", joined: daysAgo(150)),
    ]

    // MARK: Restaurants
    //
    // Distances are spread out so each Picker option (1/5/10/25 mi) shows a
    // different number of restaurants.

    static let restaurants: [Restaurant] = [
        restaurant("r1", "Casa Lumbre", "Mexican", "120 N University Ave", 0.4, 1, "flame.fill", [
            dish("d1", "Birria Tacos", "Three slow-braised beef tacos with consommé for dipping.", 12.50, [5, 5, 4, 5]),
            dish("d2", "Elote", "Grilled street corn, cotija, chile-lime crema.", 5.00, [4, 5, 4]),
            dish("d3", "Chile Relleno", "Roasted poblano stuffed with Oaxaca cheese.", 13.00, [3, 4, 3]),
            dish("d4", "Horchata", "Cinnamon rice milk, made in-house.", 3.50, [5, 4, 5, 5]),
            dish("d5", "Carnitas Burrito", "Pork carnitas, rice, beans, salsa verde.", 11.00, [4, 3, 4]),
        ]),
        restaurant("r2", "Noodle Theory", "Ramen", "45 W Center St", 0.9, 2, "takeoutbag.and.cup.and.straw.fill", [
            dish("d6", "Tonkotsu Ramen", "18-hour pork broth, chashu, soft egg.", 15.00, [5, 5, 5, 4]),
            dish("d7", "Spicy Miso Ramen", "Red miso, chili oil, ground pork, corn.", 15.50, [4, 4, 5]),
            dish("d8", "Pork Gyoza", "Six pan-fried dumplings.", 7.00, [4, 3, 4, 4]),
            dish("d9", "Karaage", "Japanese fried chicken with yuzu mayo.", 9.00, [5, 4, 4]),
        ]),
        restaurant("r3", "Stone & Ember Pizza", "Pizza", "880 E 300 S", 3.2, 2, "flame", [
            dish("d10", "Margherita", "San Marzano, fresh mozzarella, basil.", 14.00, [4, 4, 5, 3]),
            dish("d11", "Hot Honey Pepperoni", "Cup pepperoni, chili honey drizzle.", 17.00, [5, 5, 4, 5]),
            dish("d12", "Garlic Knots", "With marinara.", 6.00, [3, 3, 4]),
            dish("d13", "Caesar Salad", "Romaine, parmesan, sourdough crumbs.", 9.00, [3, 4]),
            dish("d14", "Tiramisu", "Espresso-soaked ladyfingers, mascarpone.", 8.00, [5, 4, 5]),
            dish("d15", "Wild Mushroom Pie", "Roasted mushrooms, fontina, thyme.", 18.00, [4, 5, 4]),
        ]),
        restaurant("r4", "Saffron Table", "Indian", "2210 N Canyon Rd", 4.6, 2, "leaf.fill", [
            dish("d16", "Butter Chicken", "Tandoori chicken in tomato-cream sauce.", 16.00, [5, 5, 4, 5]),
            dish("d17", "Garlic Naan", "Baked to order in the tandoor.", 4.00, [5, 5, 5]),
            dish("d18", "Chana Masala", "Chickpeas, onion, tomato, warm spices.", 13.00, [4, 3, 4]),
            dish("d19", "Mango Lassi", "Yogurt, mango, cardamom.", 4.50, [4, 4, 5]),
        ]),
        restaurant("r5", "The Daily Grind", "Café & Brunch", "17 S Main St", 8.7, 1, "cup.and.saucer.fill", [
            dish("d20", "Avocado Toast", "Sourdough, smashed avocado, chili flake, egg.", 10.00, [3, 4, 3]),
            dish("d21", "Lemon Ricotta Pancakes", "Blueberry compote, maple butter.", 12.00, [5, 5, 4]),
            dish("d22", "Breakfast Burrito", "Eggs, potatoes, chorizo, green chile.", 11.00, [4, 4, 4, 5]),
            dish("d23", "Oat Milk Latte", "Double shot, house oat milk.", 5.50, [4, 3, 4]),
            dish("d24", "Cinnamon Roll", "Cream-cheese frosting, baked daily.", 4.50, [5, 4, 5]),
        ]),
        restaurant("r6", "Harbor & Vine", "Seafood", "5600 Lakeview Pkwy", 18.3, 4, "fish.fill", [
            dish("d25", "Seared Scallops", "Brown butter, pea purée, crispy prosciutto.", 34.00, [5, 5, 4]),
            dish("d26", "Lobster Roll", "Maine lobster, lemon aioli, toasted bun.", 28.00, [4, 4, 5, 3]),
            dish("d27", "Clam Chowder", "New England style, bread bowl.", 12.00, [4, 5, 4]),
            dish("d28", "Fish & Chips", "Beer-battered cod, malt vinegar fries.", 22.00, [3, 3, 4]),
            dish("d29", "Key Lime Pie", "Graham crust, toasted meringue.", 10.00, [5, 4, 4]),
        ]),
    ]

    // MARK: - Builders
    //
    // Small helper functions keep the data above readable. Reviews are
    // generated from a list of ratings, rotating through the users so that
    // each user reviews a dish at most once (a rule from GLOSSARY.md).

    private static func restaurant(_ id: String, _ name: String, _ cuisine: String,
                                   _ address: String, _ miles: Double, _ price: Int,
                                   _ symbol: String, _ dishes: [(String) -> Dish]) -> Restaurant {
        Restaurant(id: id, name: name, cuisine: cuisine, address: address,
                   distanceMiles: miles, priceLevel: price, symbol: symbol,
                   dishes: dishes.map { $0(id) })
    }

    /// Returns a closure so `restaurant(...)` can fill in the restaurant id.
    private static func dish(_ id: String, _ name: String, _ details: String,
                             _ price: Double, _ ratings: [Int]) -> (String) -> Dish {
        { restaurantID in
            // Use the number in the dish id ("d7" -> 7) to vary who reviewed it.
            let seed = Int(id.dropFirst()) ?? 0
            let reviews = ratings.enumerated().map { index, rating in
                let user = users[(seed + index) % users.count]
                return Review(id: "\(id)-r\(index)", dishID: id, userID: user.id,
                              rating: rating,
                              text: comment(for: rating, variant: seed + index),
                              date: daysAgo(3 + (seed * 7 + index * 11) % 90))
            }
            return Dish(id: id, restaurantID: restaurantID, name: name,
                        details: details, price: price, reviews: reviews)
        }
    }

    private static func comment(for rating: Int, variant: Int) -> String {
        let pool: [String]
        switch rating {
        case 5: pool = ["Absolutely the best thing on the menu. Order it.",
                        "I dream about this one. Perfect every time.",
                        "Worth the drive alone. Don't skip it.",
                        "Flawless. Generous portion, great flavor."]
        case 4: pool = ["Really good — would order again.",
                        "Solid pick, just a touch under-seasoned.",
                        "Great flavor, portion could be bigger.",
                        "Very good, not life-changing."]
        case 3: pool = ["Fine, but there are better things here.",
                        "Okay. A little bland for the price.",
                        "Decent but forgettable."]
        default: pool = ["Wouldn't order this again.",
                         "Disappointing — cold when it arrived."]
        }
        return pool[variant % pool.count]
    }

    static func daysAgo(_ days: Int) -> Date {
        // A fixed "today" keeps screenshots identical between runs.
        let today = Date(timeIntervalSince1970: 1_795_000_000) // Nov 2026
        return Calendar.current.date(byAdding: .day, value: -days, to: today) ?? today
    }
}
