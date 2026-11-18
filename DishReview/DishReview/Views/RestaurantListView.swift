import SwiftUI

/// iPhone "Explore" tab: search + distance filter + nearby restaurants.
/// Tapping a row pushes RestaurantDetailView onto the NavigationStack.
struct RestaurantListView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState
        let results = appState.filteredRestaurants

        List {
            Section {
                DistanceFilterPicker(selection: $appState.maxDistance)
            } footer: {
                Text("\(results.count) of \(appState.restaurants.count) restaurants within \(appState.maxDistance.label)")
            }

            Section("Nearby") {
                // `NavigationLink(value:)` doesn't build the next screen here.
                // It just pushes a value onto the stack's path; the matching
                // `.navigationDestination(for: Route.self)` decides what to show.
                ForEach(results) { restaurant in
                    NavigationLink(value: Route.restaurant(restaurant.id)) {
                        RestaurantRow(restaurant: restaurant)
                    }
                }
            }
        }
        .overlay {
            if results.isEmpty {
                ContentUnavailableView.search(text: appState.searchText)
            }
        }
        .navigationTitle("Explore")
        // `.searchable` adds the system search bar and binds it to our text.
        .searchable(text: $appState.searchText, prompt: "Restaurants, cuisines, dishes")
    }
}

/// The 1 / 5 / 10 / 25 mi Picker. It takes a `@Binding` because it doesn't
/// own the value — it edits AppState's `maxDistance` that the parent passes in.
struct DistanceFilterPicker: View {
    @Binding var selection: DistanceFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Distance", systemImage: "location.circle")
                .font(.subheadline.weight(.semibold))
            Picker("Distance", selection: $selection) {
                ForEach(DistanceFilter.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    NavigationStack {
        RestaurantListView()
            .navigationDestination(for: Route.self) { _ in Text("Destination") }
    }
    .environment(AppState.preview)
}

#Preview("DistanceFilterPicker") {
    @Previewable @State var distance = DistanceFilter.five
    DistanceFilterPicker(selection: $distance).padding()
}
