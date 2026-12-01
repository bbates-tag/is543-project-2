import SwiftUI

/// Every review the signed-in user has written.
/// iPhone: rows push the dish. iPad: rows select the dish for the detail column.
struct MyReviewsView: View {
    @Environment(AppState.self) private var appState
    var dishSelection: Binding<String?>? = nil

    var body: some View {
        let reviews = appState.myReviews
        Group {
            if let dishSelection {
                List(selection: dishSelection) {
                    ForEach(reviews) { review in
                        row(review).tag(review.dishID)
                    }
                }
            } else {
                List {
                    ForEach(reviews) { review in
                        NavigationLink(value: Route.dish(review.dishID)) { row(review) }
                    }
                }
            }
        }
        .overlay {
            if reviews.isEmpty {
                ContentUnavailableView("No reviews yet", systemImage: "star.bubble",
                                       description: Text("Rate a dish and it will show up here."))
            }
        }
        .refreshable { await appState.loadAll() }
        .navigationTitle("My Reviews")
    }

    private func row(_ review: Review) -> some View {
        let dish = appState.dish(id: review.dishID)
        let restaurant = dish.flatMap { appState.restaurant(id: $0.restaurantID) }
        return ReviewRow(review: review, title: dish?.name ?? "Dish", subtitle: restaurant?.name)
            .swipeActions {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    Task {
                        do {
                            try await appState.deleteReview(dishID: review.dishID)
                        } catch {
                            appState.alertMessage = friendlyMessage(for: error)
                        }
                    }
                }
                Button("Edit", systemImage: "pencil") {
                    appState.reviewTarget = ReviewTarget(dishID: review.dishID)
                }
                .tint(.accentColor)
            }
    }
}

#Preview {
    NavigationStack {
        MyReviewsView()
            .navigationDestination(for: Route.self) { _ in Text("Dish") }
    }
    .environment(AppState.preview)
}
