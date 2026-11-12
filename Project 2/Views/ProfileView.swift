import SwiftUI

// Screen 9: Profile. Reads my Profile and my Reviews; signs out; deletes my User.
struct ProfileView: View {
    @Binding var isSignedIn: Bool
    @State private var showingEditProfile = false
    @State private var confirmingDelete = false

    var myReviews: [Review] {
        SampleData.reviews.filter { $0.userId == SampleData.me.id }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(SampleData.me.displayName)
                    Button("Edit Profile") {
                        showingEditProfile = true
                    }
                }

                Section("My Reviews") {
                    ForEach(myReviews) { review in
                        // Find the dish this review belongs to; skip the row if it's missing.
                        if let dish = SampleData.dishes.first(where: { $0.id == review.dishId }) {
                            NavigationLink(value: dish) {
                                Text("\(review.rating) ★  \(dish.name)")
                            }
                        }
                    }
                }

                Section {
                    Button("Sign Out") {
                        isSignedIn = false
                    }
                    Button("Delete Account", role: .destructive) {
                        confirmingDelete = true
                    }
                }
            }
            .navigationTitle("Profile")
            .navigationDestination(for: Dish.self) { dish in
                DishDetailView(dish: dish)
            }
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView()
            }
            .confirmationDialog("Delete your account and reviews?",
                                isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete Account", role: .destructive) {
                    isSignedIn = false   // placeholder: nothing is deleted yet
                }
            }
        }
    }
}

// Screen 10: Edit Profile. Updates my Profile.
struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var displayName = SampleData.me.displayName

    var body: some View {
        NavigationStack {
            Form {
                TextField("Display name", text: $displayName)
            }
            .navigationTitle("Edit Profile")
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
    ProfileView(isSignedIn: .constant(true))
}
