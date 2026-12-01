import SwiftUI

/// Restaurant info header + its dishes, best-rated first, and an Add Dish button.
///
/// Used in two places:
/// - iPhone: pushed on a NavigationStack; rows are NavigationLinks.
/// - iPad: the middle ("content") column of the split view; rows are
///   selectable and the chosen dish appears in the detail column.
///   For that, the parent passes `dishSelection`.
struct RestaurantDetailView: View {
    @Environment(AppState.self) private var appState
    let restaurantID: String
    var dishSelection: Binding<String?>? = nil

    var body: some View {
        if let restaurant = appState.restaurant(id: restaurantID) {
            let ranked = Array(restaurant.dishesByRating.enumerated())
            Group {
                if let dishSelection {
                    // iPad: `List(selection:)` highlights the tapped row and
                    // writes its `.tag` into the binding.
                    List(selection: dishSelection) {
                        RestaurantHeader(restaurant: restaurant)
                        Section("Dishes · best rated first") {
                            ForEach(ranked, id: \.element.id) { index, dish in
                                DishRow(dish: dish, rank: index + 1).tag(dish.id)
                            }
                        }
                    }
                } else {
                    // iPhone: push the dish onto the stack.
                    List {
                        RestaurantHeader(restaurant: restaurant)
                        Section("Dishes · best rated first") {
                            ForEach(ranked, id: \.element.id) { index, dish in
                                NavigationLink(value: Route.dish(dish.id)) {
                                    DishRow(dish: dish, rank: index + 1)
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if restaurant.dishes.isEmpty {
                    ContentUnavailableView {
                        Label("No dishes yet", systemImage: "fork.knife")
                    } description: {
                        Text("Be the first to add a dish from \(restaurant.name).")
                    } actions: {
                        Button("Add Dish") {
                            appState.dishFormTarget = .add(restaurantID: restaurant.id)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.top, 220) // sit below the header
                }
            }
            .refreshable { await appState.loadAll() }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Dish", systemImage: "plus") {
                        appState.dishFormTarget = .add(restaurantID: restaurant.id)
                    }
                }
            }
            .navigationTitle(restaurant.name)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("Restaurant not found", systemImage: "fork.knife")
        }
    }
}

private struct RestaurantHeader: View {
    let restaurant: Restaurant

    private var reviewCount: Int { restaurant.dishes.reduce(0) { $0 + $1.reviewCount } }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    Image(systemName: restaurant.symbol)
                        .font(.largeTitle)
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(Color.accentColor.gradient, in: .rect(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(restaurant.name).font(.title2.bold())
                        Text("\(restaurant.cuisine) · \(restaurant.priceText)")
                            .foregroundStyle(.secondary)
                    }
                }
                Label(restaurant.address, systemImage: "mappin.and.ellipse")
                Label("\(restaurant.distanceText) away", systemImage: "location.fill")
                Label("\(restaurant.dishes.count) dishes · \(reviewCount) reviews", systemImage: "text.bubble")
            }
            .font(.subheadline)
            .padding(.vertical, 6)
            // Header isn't a tappable row.
            .selectionDisabled()
        }
    }
}

#Preview("iPhone style") {
    NavigationStack {
        RestaurantDetailView(restaurantID: "r1")
            .navigationDestination(for: Route.self) { _ in Text("Dish") }
    }
    .environment(AppState.preview)
}

#Preview("iPad selection style") {
    @Previewable @State var selected: String? = "d1"
    NavigationStack {
        RestaurantDetailView(restaurantID: "r3", dishSelection: $selected)
    }
    .environment(AppState.preview)
}
