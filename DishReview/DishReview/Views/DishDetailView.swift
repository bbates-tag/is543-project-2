import SwiftUI

/// One dish: its per-dish star average, a rating breakdown, and every review.
struct DishDetailView: View {
    @Environment(AppState.self) private var appState
    let dishID: String

    var body: some View {
        if let dish = appState.dish(id: dishID) {
            let myReview = appState.myReview(forDish: dish.id)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(dish.name).font(.title.bold())
                        if let restaurant = appState.restaurant(id: dish.restaurantID) {
                            Text("\(restaurant.name) · \(dish.formattedPrice)")
                                .foregroundStyle(.secondary)
                        }
                        Text(dish.details)
                    }
                    .padding(.vertical, 4)
                }

                Section("Average rating") {
                    RatingSummary(dish: dish)
                }

                Section {
                    Button {
                        // Setting this shows the sheet attached in RootView.
                        appState.reviewTarget = ReviewTarget(dishID: dish.id)
                    } label: {
                        Label(myReview == nil ? "Write a Review" : "Edit Your Review",
                              systemImage: myReview == nil ? "square.and.pencil" : "pencil")
                    }
                }

                Section("Reviews (\(dish.reviewCount))") {
                    ForEach(dish.reviews.sorted { $0.date > $1.date }) { review in
                        ReviewRow(review: review,
                                  title: appState.user(id: review.userID)?.displayName ?? "Someone",
                                  isMine: review.userID == appState.currentUserID)
                    }
                }
            }
            .navigationTitle(dish.name)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("Pick a dish", systemImage: "fork.knife",
                                   description: Text("Choose a dish to see its reviews."))
        }
    }
}

/// Big average number, stars, and a 5→1 bar chart of how reviews break down.
private struct RatingSummary: View {
    let dish: Dish

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(spacing: 4) {
                Text(dish.averageRating, format: .number.precision(.fractionLength(1)))
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                StarRatingView(rating: dish.averageRating, size: 16)
                Text("\(dish.reviewCount) reviews")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 4) {
                ForEach((1...5).reversed(), id: \.self) { stars in
                    let count = dish.reviews.filter { $0.rating == stars }.count
                    HStack(spacing: 6) {
                        Text("\(stars)").font(.caption.monospacedDigit()).frame(width: 10)
                        // GeometryReader tells us the available width so the
                        // bar can be a fraction of it.
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.systemFill))
                                Capsule().fill(.yellow)
                                    .frame(width: dish.reviewCount == 0 ? 0 :
                                            geo.size.width * CGFloat(count) / CGFloat(dish.reviewCount))
                            }
                        }
                        .frame(height: 6)
                        Text("\(count)").font(.caption.monospacedDigit()).frame(width: 14)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    NavigationStack {
        DishDetailView(dishID: "d6")
    }
    .environment(AppState.preview)
}
