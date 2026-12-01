import SwiftUI

/// The signed-in user's profile: display name (editable), stats, their
/// reviews, Sign Out, and Delete Account.
struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @State private var confirmSignOut = false
    @State private var confirmDeleteAccount = false
    @State private var isEditingName = false
    @State private var draftName = ""
    @State private var isWorking = false

    var body: some View {
        let reviews = appState.myReviews
        let average = reviews.isEmpty ? 0 :
            Double(reviews.reduce(0) { $0 + $1.rating }) / Double(reviews.count)

        List {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(appState.profile?.displayName ?? "…").font(.title2.bold())
                        Text(appState.email).foregroundStyle(.secondary)
                        if let joined = appState.profile?.createdAt {
                            Text("Member since \(joined.formatted(.dateTime.month(.wide).year()))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 6)

                Button("Edit Display Name", systemImage: "pencil") {
                    draftName = appState.profile?.displayName ?? ""
                    isEditingName = true
                }
                .disabled(appState.profile == nil || isWorking)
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

            Section {
                Button(role: .destructive) {
                    confirmDeleteAccount = true
                } label: {
                    if isWorking {
                        HStack { ProgressView(); Text("Deleting account…") }
                    } else {
                        Text("Delete Account")
                    }
                }
                .disabled(isWorking)
            } footer: {
                Text("Deletes your profile and all your reviews. Dishes you added stay for others to review.")
            }
        }
        .navigationTitle("Profile")
        .refreshable { await appState.loadAll() }
        .confirmationDialog("Sign out of What's Good?", isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) { Task { await appState.signOut() } }
        }
        .confirmationDialog("Delete your account?", isPresented: $confirmDeleteAccount, titleVisibility: .visible) {
            Button("Delete Account", role: .destructive) { Task { await deleteAccount() } }
        } message: {
            Text("This permanently deletes your account and your \(reviews.count) review(s). It can't be undone.")
        }
        .alert("Display name", isPresented: $isEditingName) {
            TextField("Display name", text: $draftName)
                .textInputAutocapitalization(.words)
            Button("Cancel", role: .cancel) {}
            Button("Save") { Task { await saveName() } }
        } message: {
            Text("Shown next to your reviews. 1–40 characters.")
        }
    }

    private func saveName() async {
        let name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...40).contains(name.count), name != appState.profile?.displayName else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await appState.updateDisplayName(name)
        } catch {
            appState.alertMessage = friendlyMessage(for: error)
        }
    }

    private func deleteAccount() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await appState.deleteAccount()
        } catch {
            appState.alertMessage = friendlyMessage(for: error)
        }
    }
}

#Preview {
    NavigationStack { ProfileView() }
        .environment(AppState.preview)
}
