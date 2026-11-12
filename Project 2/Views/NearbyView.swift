import SwiftUI
import MapKit

// Screen 3: Nearby. Reads Restaurants (map + list + search).
struct NearbyView: View {
    @State private var searchText = ""

    // Placeholder search: filters the sample list. Later this calls MKLocalSearch.
    var restaurants: [Restaurant] {
        if searchText.isEmpty {
            return SampleData.restaurants
        }
        return SampleData.restaurants.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            // VStack stacks its children vertically.
            VStack {
                Map {
                    // ForEach builds one Marker per restaurant (like .map() in JSX).
                    ForEach(restaurants) { restaurant in
                        Marker(restaurant.name, coordinate: CLLocationCoordinate2D(
                            latitude: restaurant.latitude, longitude: restaurant.longitude))
                    }
                }
                .frame(height: 250)

                List(restaurants) { restaurant in
                    // NavigationLink(value:) pushes a value; the matching
                    // .navigationDestination below decides which screen to show for it.
                    NavigationLink(value: restaurant) {
                        VStack(alignment: .leading) {
                            Text(restaurant.name)
                            Text("\(SampleData.dishes(for: restaurant).count) dishes")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Nearby")
            .searchable(text: $searchText, prompt: "Search restaurants")
            // `Restaurant.self` means "the Restaurant type itself" (like typeof(Restaurant) in C#).
            .navigationDestination(for: Restaurant.self) { restaurant in
                RestaurantDetailView(restaurant: restaurant)
            }
            .navigationDestination(for: Dish.self) { dish in
                DishDetailView(dish: dish)
            }
        }
    }
}

#Preview {
    NearbyView()
}
