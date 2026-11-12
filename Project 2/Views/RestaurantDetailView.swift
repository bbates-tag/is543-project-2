import SwiftUI

// Screen 4: Restaurant Detail. Reads Restaurant and its Dishes (best first).
struct RestaurantDetailView: View {
    let restaurant: Restaurant
    @State private var showingAddDish = false

    var body: some View {
        List {
            // `if let` here shows the row only when there is an address.
            if let address = restaurant.address {
                Text(address)
                    .foregroundStyle(.secondary)
            }

            Section("Dishes") {
                ForEach(SampleData.dishes(for: restaurant)) { dish in
                    NavigationLink(value: dish) {
                        // HStack lays its children out left to right.
                        HStack {
                            Text(dish.name)
                            Spacer()   // pushes the rating to the right edge
                            Text(dish.ratingLabel)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(restaurant.name)
        .toolbar {
            Button("Add Dish", systemImage: "plus") {
                showingAddDish = true
            }
        }
        // A sheet slides up while showingAddDish is true, and sets it back to false when closed.
        .sheet(isPresented: $showingAddDish) {
            DishFormView(dish: nil)   // nil = add mode
        }
    }
}

#Preview {
    NavigationStack {
        RestaurantDetailView(restaurant: SampleData.restaurants[0])
    }
}
