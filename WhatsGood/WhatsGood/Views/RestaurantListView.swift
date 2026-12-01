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
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(results.count) of \(appState.restaurants.count) restaurants within \(appState.maxDistance.label)")
                    LocationNote()
                }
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
            LoadStateOverlay(isEmpty: results.isEmpty) {
                if appState.searchText.isEmpty {
                    ContentUnavailableView("No restaurants within \(appState.maxDistance.label)",
                                           systemImage: "location.slash",
                                           description: Text(emptyHint))
                } else {
                    ContentUnavailableView.search(text: appState.searchText)
                }
            }
        }
        // Pull down to reload everything from Supabase.
        .refreshable { await appState.loadAll() }
        .navigationTitle("Explore")
        // `.searchable` adds the system search bar and binds it to our text.
        .searchable(text: $appState.searchText, prompt: "Restaurants, cuisines, dishes")
    }
}

extension RestaurantListView {
    /// "Try a larger distance", or — when even 25 mi is empty — how far away
    /// the nearest restaurant is, since the sample data is all around Provo.
    fileprivate var emptyHint: String {
        guard let nearest = appState.nearestRestaurantMiles,
              nearest > DistanceFilter.allCases.last!.rawValue else {
            return "Try a larger distance."
        }
        let miles = nearest.formatted(.number.precision(.fractionLength(0)))
        return "The nearest restaurant is \(miles) mi away. The sample restaurants are around Provo, UT."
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

/// Says where distances are measured from.
struct LocationNote: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        if appState.location.isDenied {
            Text("Location is off, so distances are from BYU campus. You can turn it on in Settings.")
        } else if appState.location.isUsingFallback {
            Text("Distances are from BYU campus until your location is found.")
        }
    }
}

/// Covers a list with a spinner while the first load is running, an error
/// with a Retry button if it failed, or the given empty view if there's
/// simply nothing to show.
struct LoadStateOverlay<Empty: View>: View {
    @Environment(AppState.self) private var appState
    let isEmpty: Bool
    @ViewBuilder var empty: () -> Empty

    var body: some View {
        switch appState.loadState {
        case .idle, .loading:
            if appState.restaurants.isEmpty {
                ProgressView("Loading restaurants…")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't load restaurants", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await appState.loadAll() } }
                    .buttonStyle(.borderedProminent)
            }
        case .loaded:
            if isEmpty { empty() }
        }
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
