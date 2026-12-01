import SwiftUI

/// Add or edit the signed-in user's review of one dish.
/// Save inserts or updates the row in Supabase; Delete removes it. Only the
/// author's own review ever reaches this form (it's looked up by user id).
struct ReviewFormView: View {
    @Environment(AppState.self) private var appState
    /// `dismiss` is an action SwiftUI provides; calling it closes this sheet.
    @Environment(\.dismiss) private var dismiss

    let dishID: String

    // The form edits *draft* copies in @State. AppState is only touched when
    // the user taps Save, so Cancel throws the changes away for free.
    @State private var rating = 0
    @State private var text = ""
    @State private var didLoad = false
    @State private var confirmDelete = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var existing: Review? { appState.myReview(forDish: dishID) }
    private var isEditing: Bool { existing != nil }

    var body: some View {
        NavigationStack {
            Form {
                if let dish = appState.dish(id: dishID) {
                    Section {
                        LabeledContent("Dish", value: dish.name)
                        if let restaurant = appState.restaurant(id: dish.restaurantID) {
                            LabeledContent("Restaurant", value: restaurant.name)
                        }
                    }
                }

                Section {
                    HStack {
                        Spacer()
                        // `$rating` passes a Binding to our @State. The star
                        // view writes to it when tapped; we read it here.
                        StarRatingView(selection: $rating, size: 36)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("Your rating")
                } footer: {
                    Text(rating == 0 ? "Tap a star to rate." : ratingWord)
                }

                Section("Your review (optional)") {
                    TextField("What stood out? Would you order it again?", text: $text, axis: .vertical)
                        .lineLimit(4...10)
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }

                if isEditing {
                    Section {
                        Button("Delete Review", role: .destructive) { confirmDelete = true }
                            .disabled(isSaving)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Review" : "Add Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { Task { await save() } }
                            .disabled(rating == 0) // a rating is required
                    }
                }
            }
            .interactiveDismissDisabled(isSaving)
            .confirmationDialog("Delete your review?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    Task { await delete() }
                }
            }
            .onAppear {
                // Load the existing review once, so editing starts pre-filled.
                guard !didLoad else { return }
                didLoad = true
                if let existing {
                    rating = existing.rating
                    text = existing.text
                }
            }
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await appState.saveReview(dishID: dishID, rating: rating,
                                          text: text.trimmingCharacters(in: .whitespacesAndNewlines))
            dismiss()
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private func delete() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await appState.deleteReview(dishID: dishID)
            dismiss()
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private var ratingWord: String {
        ["", "Wouldn't order again", "Meh", "Fine", "Really good", "Must order"][rating]
    }
}

#Preview("Add") {
    Text("Dish screen")
        .sheet(isPresented: .constant(true)) {
            ReviewFormView(dishID: "d1")
        }
        .environment(AppState.preview)
}

#Preview("Edit") {
    Text("Dish screen")
        .sheet(isPresented: .constant(true)) {
            ReviewFormView(dishID: "d10")
        }
        .environment(AppState.preview)
}
