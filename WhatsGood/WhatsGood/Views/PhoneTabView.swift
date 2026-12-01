import SwiftUI

/// iPhone layout (compact width): a TabView with a NavigationStack in each tab.
///
/// NavigationStack vs NavigationSplitView:
/// - `NavigationStack` is a single column. Screens are *pushed* on top of
///   each other and you go back with the back button. Great for narrow
///   screens. Each tab gets its own stack so switching tabs keeps your place.
/// - `NavigationSplitView` (see IPadSplitView) shows 2–3 columns side by side.
///   Selecting in one column changes what the next column shows.
struct PhoneTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.selectedTab) {
            // `path:` binds the stack to an array of Routes. Pushing a link
            // appends to it; going back removes from it. Because it lives in
            // AppState we can also set it in code (used for screenshots).
            NavigationStack(path: $appState.explorePath) {
                RestaurantListView()
                    .navigationDestination(for: Route.self, destination: destination)
            }
            .tabItem { Label("Explore", systemImage: "fork.knife") }
            .tag(AppTab.explore)

            NavigationStack(path: $appState.myReviewsPath) {
                MyReviewsView()
                    .navigationDestination(for: Route.self, destination: destination)
            }
            .tabItem { Label("My Reviews", systemImage: "star.bubble") }
            .tag(AppTab.myReviews)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle") }
            .tag(AppTab.profile)
        }
    }

    /// Turns a Route value into the screen to show.
    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .restaurant(let id): RestaurantDetailView(restaurantID: id)
        case .dish(let id): DishDetailView(dishID: id)
        }
    }
}

#Preview {
    PhoneTabView().environment(AppState.preview)
}
