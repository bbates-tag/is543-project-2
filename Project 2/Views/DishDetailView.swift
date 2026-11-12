import SwiftUI

// Screen 5: Dish Detail. Reads Dish, its Reviews, and its photo.
struct DishDetailView: View {
    let dish: Dish
    @State private var showingEditDish = false
    @State private var showingReviewForm = false
    @State private var showingPhotoPicker = false

    // My existing review of this dish, or nil. A user has at most one review per dish.
    var myReview: Review? {
        SampleData.reviews(for: dish).first { $0.userId == SampleData.me.id }
    }

    var body: some View {
        List {
            Section {
                // Placeholder for the dish photo.
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .foregroundStyle(.secondary)
                Button("Add or Replace Photo") {
                    showingPhotoPicker = true
                }
            }

            Section {
                Text(dish.ratingLabel)
                if let description = dish.description {
                    Text(description)
                }
                if let price = dish.price {
                    Text(price, format: .currency(code: "USD"))
                }
            }

            Section("Reviews") {
                // `a == nil ? x : y` is the same ternary operator as in C# / JS.
                Button(myReview == nil ? "Add Review" : "Edit Your Review") {
                    showingReviewForm = true
                }
                ForEach(SampleData.reviews(for: dish)) { review in
                    VStack(alignment: .leading) {
                        Text("\(review.rating) ★  \(SampleData.displayName(for: review.userId))")
                        if let comment = review.comment {
                            Text(comment)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(dish.name)
        .toolbar {
            // Only the dish creator sees Edit.
            if dish.createdBy == SampleData.me.id {
                Button("Edit") {
                    showingEditDish = true
                }
            }
        }
        .sheet(isPresented: $showingEditDish) {
            DishFormView(dish: dish)
        }
        .sheet(isPresented: $showingReviewForm) {
            ReviewFormView(dish: dish, review: myReview)
        }
        .sheet(isPresented: $showingPhotoPicker) {
            PhotoPickerPlaceholderView()
        }
    }
}

// Screen 8: Photo Picker (placeholder). Creates, updates, or deletes the Dish photo.
struct PhotoPickerPlaceholderView: View {
    // @Environment reads a value SwiftUI provides. `dismiss` closes this sheet.
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Text("The system photo picker goes here.")
                .navigationTitle("Dish Photo")
                .toolbar {
                    Button("Done") { dismiss() }
                }
        }
    }
}

#Preview {
    NavigationStack {
        DishDetailView(dish: SampleData.dishes[0])
    }
}
