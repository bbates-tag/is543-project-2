import SwiftUI

/// The signed-in user's info, their reviews, and Sign Out.
struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @State private var confirmSignOut = false

    var body: some View {
        let reviews = appState.myReviews
        let average = reviews.isEmpty ? 0 :
            Double(reviews.reduce(0) { $0 + $1.rating }) / Double(reviews.count)

        List {
            if let user = appState.currentUser {
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: user.avatarSymbol)
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(user.displayName).font(.title2.bold())
                            Text(user.email).foregroundStyle(.secondary)
                            Text("Member since \(user.joined.formatted(.dateTime.month(.wide).year()))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section {
                    LabeledContent("Reviews written", value: "\(reviews.count)")
                    LabeledContent("Average rating given") {
                        HStack(spacing: 6) {
                            StarRatingView(rating: average, size: 12)
                            Text(average, format: .number.precision(.fractionLength(1)))
                        }
                    }
                }
            }

            Section("My Reviews") {
                if reviews.isEmpty {
                    Text("You haven't reviewed any dishes yet.").foregroundStyle(.secondary)
                }
                ForEach(reviews) { review in
                    let dish = appState.dish(id: review.dishID)
                    Button {
                        appState.reviewTarget = ReviewTarget(dishID: review.dishID)
                    } label: {
                        ReviewRow(review: review, title: dish?.name ?? "Dish",
                                  subtitle: dish.flatMap { appState.restaurant(id: $0.restaurantID)?.name })
                    }
                    .buttonStyle(.plain) // keep normal text colors inside the button
                }
            }

            Section {
                Button("Sign Out", role: .destructive) { confirmSignOut = true }
            }
        }
        .navigationTitle("Profile")
        .confirmationDialog("Sign out of DishReview?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) { appState.signOut() }
        }
    }
}

#Preview {
    NavigationStack { ProfileView() }
        .environment(AppState.preview)
}
