import SwiftUI

/// One dish: its per-dish star average, a rating breakdown, and every review.
/// The dish's creator also gets Edit and Delete in the toolbar.
struct DishDetailView: View {
    @Environment(AppState.self) private var appState
    let dishID: String

    @State private var confirmDelete = false
    @State private var isDeleting = false
    /// Shown after a report goes through.
    @State private var reportThanks = false

    var body: some View {
        if let dish = appState.dish(id: dishID) {
            let myReview = appState.myReview(forDish: dish.id)
            let isLoading = appState.loadingReviewsFor.contains(dish.id)
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(dish.name).font(.title.bold())
                        if let restaurant = appState.restaurant(id: dish.restaurantID) {
                            Text([restaurant.name, dish.formattedPrice]
                                    .filter { !$0.isEmpty }.joined(separator: " · "))
                                .foregroundStyle(.secondary)
                        }
                        if !dish.details.isEmpty {
                            Text(dish.details)
                        }
                        if appState.isMine(dish) {
                            Label("You added this dish", systemImage: "person.crop.circle.badge.checkmark")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !dish.confirmed {
                            HStack(spacing: 6) {
                                UnconfirmedBadge()
                                Text("Nobody but its creator has reviewed this dish yet.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    RatingSummary(dish: dish)
                } header: {
                    Text("Average rating")
                } footer: {
                    if !dish.isRanked {
                        Text("Dishes get a rank once they have \(Dish.reviewsToRank) reviews.")
                    }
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
                    if isLoading && dish.reviews.isEmpty {
                        HStack { Spacer(); ProgressView(); Spacer() }
                    } else if dish.reviews.isEmpty {
                        Text("No reviews yet. Be the first!")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(dish.reviews.sorted { $0.date > $1.date }) { review in
                        let isMine = review.userID == appState.currentUserID
                        ReviewRow(review: review, title: review.authorName, isMine: isMine)
                            // Long-press someone else's review to report it.
                            .contextMenu {
                                if !isMine {
                                    reportMenu("Report Review") { reason in
                                        try await appState.reportReview(id: review.id, dishID: dish.id, reason: reason)
                                    }
                                }
                            }
                    }
                }
            }
            // Runs when the screen appears (and again if dishID changes, e.g.
            // a new selection on iPad). Cancelled automatically on leave.
            .task(id: dishID) { await appState.loadReviews(forDish: dishID) }
            .refreshable { await appState.loadReviews(forDish: dishID) }
            .navigationTitle(dish.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Only the dish creator sees these. The database enforces the
                // same rule with row level security, so hiding them is just UI.
                if !appState.isMine(dish) {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            reportMenu("Report Dish") { reason in
                                try await appState.reportDish(id: dish.id, reason: reason)
                            }
                        } label: {
                            Label("Dish options", systemImage: "ellipsis.circle")
                        }
                    }
                }
                if appState.isMine(dish) {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button("Edit Dish", systemImage: "pencil") {
                                appState.dishFormTarget = .edit(dishID: dish.id)
                            }
                            Button("Delete Dish", systemImage: "trash", role: .destructive) {
                                confirmDelete = true
                            }
                        } label: {
                            if isDeleting { ProgressView() } else { Label("Dish options", systemImage: "ellipsis.circle") }
                        }
                        .disabled(isDeleting)
                    }
                }
            }
            .alert("Thanks for reporting", isPresented: $reportThanks) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Content reported by 3 people is hidden automatically.")
            }
            .confirmationDialog("Delete \(dish.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete Dish", role: .destructive) {
                    Task {
                        isDeleting = true
                        defer { isDeleting = false }
                        do {
                            try await appState.deleteDish(id: dish.id)
                        } catch {
                            appState.alertMessage = friendlyMessage(for: error)
                        }
                    }
                }
            } message: {
                Text("Its \(dish.reviewCount) review(s) will be deleted too. This can't be undone.")
            }
        } else {
            ContentUnavailableView("Pick a dish", systemImage: "fork.knife",
                                   description: Text("Choose a dish to see its reviews."))
        }
    }
}

extension DishDetailView {
    /// A submenu listing the report reasons; picking one sends the report.
    fileprivate func reportMenu(_ title: String,
                                send: @escaping (ReportReason) async throws -> Void) -> some View {
        Menu {
            ForEach(ReportReason.allCases) { reason in
                Button(reason.label) {
                    Task {
                        do {
                            try await send(reason)
                            reportThanks = true
                        } catch {
                            appState.alertMessage = friendlyMessage(for: error)
                        }
                    }
                }
            }
        } label: {
            Label(title, systemImage: "flag")
        }
    }
}

/// Big average number, stars, and a 5→1 bar chart of how reviews break down.
private struct RatingSummary: View {
    let dish: Dish

    var body: some View {
        HStack(alignment: .center, spacing: 20) {
            VStack(spacing: 4) {
                if dish.reviewCount == 0 {
                    Text("–")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                } else {
                    Text(dish.averageRating, format: .number.precision(.fractionLength(1)))
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .contentTransition(.numericText(value: dish.averageRating))
                        .animation(.default, value: dish.averageRating)
                }
                StarRatingView(rating: dish.averageRating, size: 16)
                Text("\(dish.reviewCount) review\(dish.reviewCount == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 4) {
                ForEach((1...5).reversed(), id: \.self) { stars in
                    let count = dish.reviews.filter { $0.rating == stars }.count
                    let total = max(dish.reviews.count, 1)
                    HStack(spacing: 6) {
                        Text("\(stars)").font(.caption.monospacedDigit()).frame(width: 10)
                        // GeometryReader tells us the available width so the
                        // bar can be a fraction of it.
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.systemFill))
                                Capsule().fill(.yellow)
                                    .frame(width: geo.size.width * CGFloat(count) / CGFloat(total))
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
        DishDetailView(dishID: "d1")
    }
    .environment(AppState.preview)
}
