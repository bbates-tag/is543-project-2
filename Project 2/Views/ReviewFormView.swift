import SwiftUI

// Screen 7: Add / Edit Review. Creates, updates, or deletes a Review.
struct ReviewFormView: View {
    let dish: Dish
    let review: Review?   // nil = adding a new review
    @Environment(\.dismiss) private var dismiss
    @State private var rating: Int
    @State private var comment: String

    init(dish: Dish, review: Review?) {
        self.dish = dish
        self.review = review
        _rating = State(initialValue: review?.rating ?? 5)
        _comment = State(initialValue: review?.comment ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(dish.name) {
                    HStack {
                        // `1...5` is a closed range: 1, 2, 3, 4, 5.
                        // `id: \.self` tells ForEach to use each number as its own id.
                        ForEach(1...5, id: \.self) { star in
                            Button {
                                rating = star
                            } label: {
                                Image(systemName: star <= rating ? "star.fill" : "star")
                            }
                        }
                    }
                    // Without this, tapping anywhere in the row would fire every button in it.
                    .buttonStyle(.borderless)

                    TextField("Comment (optional)", text: $comment, axis: .vertical)
                }

                if review != nil {
                    Button("Delete Review", role: .destructive) {
                        dismiss()   // placeholder
                    }
                }
            }
            .navigationTitle(review == nil ? "Add Review" : "Edit Review")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { dismiss() }   // placeholder
                }
            }
        }
    }
}

#Preview {
    ReviewFormView(dish: SampleData.dishes[0], review: nil)
}
