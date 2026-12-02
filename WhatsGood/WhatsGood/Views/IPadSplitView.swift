import SwiftUI

/// iPad layout (regular width): a three-column NavigationSplitView.
///
///   sidebar            content                 detail
///   ─────────────      ──────────────────      ─────────────────
///   restaurants   →    that restaurant's   →   the selected dish
///   + My Reviews       dishes (by rating)      and its reviews
///   + Profile
///
/// Instead of pushing screens, each column shows whatever is *selected* in
/// the column to its left. The selections live in AppState
/// (`sidebarSelection`, `selectedDishID`).
struct IPadSplitView: View {
    @Environment(AppState.self) private var appState

    /// Ask for all three columns to be visible when there's room.
    @State private var columnVisibility = NavigationSplitViewVisibility.all

    var body: some View {
        @Bindable var appState = appState

        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebar
        } content: {
            content
                .navigationSplitViewColumnWidth(min: 320, ideal: 380)
        } detail: {
            // NavigationStack in the detail column gives it its own nav bar.
            NavigationStack {
                if let dishID = appState.selectedDishID {
                    DishDetailView(dishID: dishID)
                } else {
                    ContentUnavailableView("Pick a dish", systemImage: "fork.knife",
                                           description: Text("Choose a dish to see its star average and reviews."))
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        // A new restaurant means the old dish no longer applies.
        .onChange(of: appState.sidebarSelection) { _, _ in
            appState.selectedDishID = nil
        }
    }

    // MARK: Columns

    private var sidebar: some View {
        @Bindable var appState = appState
        let results = appState.filteredRestaurants

        // `List(selection:)` + `.tag(...)` is how a split view sidebar works:
        // tapping a row writes its tag into `sidebarSelection`.
        return List(selection: $appState.sidebarSelection) {
            Section {
                DistanceFilterPicker(selection: $appState.maxDistance)
                    .selectionDisabled()
            } footer: {
                LocationNote()
            }
            Section("Nearby · \(results.count) within \(appState.maxDistance.label)") {
                ForEach(results) { restaurant in
                    RestaurantRow(restaurant: restaurant)
                        .tag(SidebarItem.restaurant(restaurant.id))
                }
                if results.isEmpty, appState.loadState == .loaded, appState.placesState == .loaded {
                    Text("No matches").foregroundStyle(.secondary).selectionDisabled()
                }
            }
            Section("You") {
                Label("My Reviews", systemImage: "star.bubble").tag(SidebarItem.myReviews)
                Label("Profile", systemImage: "person.crop.circle").tag(SidebarItem.profile)
            }
        }
        .overlay {
            // Spinner / error + Retry; the "No matches" row covers empty.
            LoadStateOverlay(isEmpty: results.isEmpty) { EmptyView() }
        }
        .refreshable {
            await appState.loadAll()
            await appState.searchPlaces()
        }
        .navigationTitle("Explore")
        .searchable(text: $appState.searchText, placement: .sidebar, prompt: "Restaurants, dishes")
        .navigationSplitViewColumnWidth(min: 300, ideal: 340)
    }

    @ViewBuilder
    private var content: some View {
        @Bindable var appState = appState

        switch appState.sidebarSelection {
        case .restaurant(let id):
            RestaurantDetailView(restaurantID: id, dishSelection: $appState.selectedDishID)
        case .myReviews:
            MyReviewsView(dishSelection: $appState.selectedDishID)
        case .profile:
            ProfileView()
        case nil:
            ContentUnavailableView("Pick a restaurant", systemImage: "building.2",
                                   description: Text("Choose a restaurant from the sidebar."))
        }
    }
}

#Preview(traits: .landscapeLeft) {
    let state = AppState.preview
    state.sidebarSelection = .restaurant("r2")
    return IPadSplitView().environment(state)
}
