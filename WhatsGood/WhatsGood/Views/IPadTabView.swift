import SwiftUI

/// iPad layout (regular width): the same three tabs as iPhone. On iPadOS 18+
/// the tab bar sits at the top center of the screen.
///
///   Explore      restaurants  →  that restaurant's dishes  →  the dish
///   My Reviews   your reviews →  the dish
///   Profile      your profile
///
/// Inside a tab, each split-view column shows whatever is *selected* in the
/// column to its left. The selections live in AppState.
struct IPadTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            IPadExploreView()
                .tabItem { Label("Explore", systemImage: "fork.knife") }
                .tag(AppTab.explore)

            IPadMyReviewsView()
                .tabItem { Label("My Reviews", systemImage: "star.bubble") }
                .tag(AppTab.myReviews)

            NavigationStack { ProfileView() }
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(AppTab.profile)
        }
    }
}

// MARK: - Explore

/// Restaurants (sidebar) → dishes (content) → dish (detail).
///
/// In portrait there isn't room for all three columns, so iPadOS hides the
/// restaurant list behind a button. To make that obvious:
/// - the list is shown automatically while no restaurant is picked,
/// - picking one tucks the list away so the dishes are visible,
/// - the empty screens have a "Show Restaurants" button.
struct IPadExploreView: View {
    @Environment(AppState.self) private var appState
    @State private var columnVisibility = NavigationSplitViewVisibility.all

    var body: some View {
        @Bindable var appState = appState

        // GeometryReader tells us the width/height, i.e. portrait or landscape.
        GeometryReader { geometry in
            let isPortrait = geometry.size.width < geometry.size.height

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
                    } else if appState.selectedRestaurantID == nil {
                        pickRestaurantPrompt
                    } else {
                        ContentUnavailableView("Pick a dish", systemImage: "fork.knife",
                                               description: Text("Choose a dish to see its star average and reviews."))
                    }
                }
            }
            .navigationSplitViewStyle(.balanced)
            .onChange(of: appState.selectedRestaurantID) { _, newValue in
                // A new restaurant means the old dish no longer applies.
                appState.selectedDishID = nil
                if isPortrait, newValue != nil {
                    withAnimation { columnVisibility = .doubleColumn }
                }
            }
            .onAppear {
                if appState.selectedRestaurantID == nil { columnVisibility = .all }
            }
        }
    }

    private var sidebar: some View {
        @Bindable var appState = appState
        let results = appState.filteredRestaurants

        // `List(selection:)` + `.tag(...)` is how a split view sidebar works:
        // tapping a row writes its tag into `selectedRestaurantID`.
        return List(selection: $appState.selectedRestaurantID) {
            Section {
                DistanceFilterPicker(selection: $appState.maxDistance)
                    .selectionDisabled()
            } footer: {
                LocationNote()
            }
            Section("Nearby · \(results.count) within \(appState.maxDistance.label)") {
                ForEach(results) { restaurant in
                    RestaurantRow(restaurant: restaurant)
                        .tag(restaurant.id)
                }
                if results.isEmpty, appState.loadState == .loaded, appState.placesState == .loaded {
                    Text("No matches").foregroundStyle(.secondary).selectionDisabled()
                }
            }
        }
        .overlay {
            // Spinner / error + Retry; the "No matches" row covers empty.
            LoadStateOverlay(isEmpty: results.isEmpty) { EmptyView() }
        }
        .refreshable {
            await appState.loadAll()
            await appState.searchPlaces(force: true)
        }
        .navigationTitle("Restaurants")
        .searchable(text: $appState.searchText, placement: .sidebar, prompt: "Restaurants, dishes")
        .navigationSplitViewColumnWidth(min: 300, ideal: 340)
    }

    @ViewBuilder
    private var content: some View {
        @Bindable var appState = appState

        if let id = appState.selectedRestaurantID {
            RestaurantDetailView(restaurantID: id, dishSelection: $appState.selectedDishID)
        } else {
            pickRestaurantPrompt
        }
    }

    private var pickRestaurantPrompt: some View {
        ContentUnavailableView {
            Label("Pick a restaurant", systemImage: "building.2")
        } description: {
            Text("Choose one from the restaurant list to see its dishes.")
        } actions: {
            Button("Show Restaurants", systemImage: "sidebar.left") {
                withAnimation { columnVisibility = .all }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - My Reviews

/// Your reviews (sidebar) → the dish (detail).
struct IPadMyReviewsView: View {
    @Environment(AppState.self) private var appState
    @State private var columnVisibility = NavigationSplitViewVisibility.all

    var body: some View {
        @Bindable var appState = appState

        GeometryReader { geometry in
            let isPortrait = geometry.size.width < geometry.size.height

            NavigationSplitView(columnVisibility: $columnVisibility) {
                MyReviewsView(dishSelection: $appState.selectedReviewDishID)
                    .navigationSplitViewColumnWidth(min: 320, ideal: 380)
            } detail: {
                NavigationStack {
                    if let dishID = appState.selectedReviewDishID {
                        DishDetailView(dishID: dishID)
                    } else {
                        ContentUnavailableView {
                            Label("Pick a review", systemImage: "star.bubble")
                        } description: {
                            Text("Choose one of your reviews to see the dish.")
                        } actions: {
                            if !appState.myReviews.isEmpty {
                                Button("Show My Reviews", systemImage: "sidebar.left") {
                                    withAnimation { columnVisibility = .all }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                }
            }
            .navigationSplitViewStyle(.balanced)
            .onChange(of: appState.selectedReviewDishID) { _, newValue in
                if isPortrait, newValue != nil {
                    withAnimation { columnVisibility = .detailOnly }
                }
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    let state = AppState.preview
    state.selectedRestaurantID = "place-r2"
    return IPadTabView().environment(state)
}
