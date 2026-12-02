import SwiftUI

/// Add a dish to a restaurant, or edit a dish you created.
/// One form serves both: `target` says which.
struct DishFormView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let target: DishFormTarget

    // Draft copies: AppState and the server are only touched on Save, so
    // Cancel throws the changes away for free.
    @State private var name = ""
    @State private var details = ""
    @State private var priceText = ""
    @State private var didLoad = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    /// Similar dishes found on Save; non-empty shows "Did you mean…?".
    @State private var similar: [SimilarDish] = []
    /// Set after the user chooses "Add Anyway", so Save skips the check.
    @State private var skipSimilarCheck = false

    /// You must be this close to a restaurant to add a dish to it. It's
    /// checked in the app (the server can't verify GPS), which stops casual
    /// trolling from the couch.
    static let maxAddDistanceMiles = 0.5

    private var isEditing: Bool {
        if case .edit = target { true } else { false }
    }

    private var restaurantID: String? {
        switch target {
        case .add(let restaurantID): restaurantID
        case .edit(let dishID): appState.dish(id: dishID)?.restaurantID
        }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// `nil` when the field is empty; `.some(nil)` when it isn't a valid price.
    private var parsedPrice: Double?? {
        let cleaned = priceText.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "$", with: "")
        if cleaned.isEmpty { return .some(nil) }
        guard let value = Double(cleaned), value >= 0, value < 1_000_000 else { return nil }
        return .some(value)
    }

    /// Why adding is blocked by location, or nil if it's allowed.
    /// Editing your own dish has no location requirement.
    private var locationProblem: String? {
        guard !isEditing else { return nil }
        let location = appState.location
        if location.isDenied {
            return "Turn on location for What's Good? in Settings to add dishes. You need to be at the restaurant."
        }
        guard location.location != nil else {
            return "Finding your location… You need to be at the restaurant to add a dish."
        }
        guard let restaurantID, let restaurant = appState.restaurant(id: restaurantID) else { return nil }
        if restaurant.distanceMiles > Self.maxAddDistanceMiles {
            let miles = restaurant.distanceMiles.formatted(.number.precision(.fractionLength(1)))
            return "You're \(miles) mi away. You need to be at \(restaurant.name) (within \(Self.maxAddDistanceMiles.formatted()) mi) to add a dish."
        }
        return nil
    }

    private var canSave: Bool {
        (1...80).contains(trimmedName.count) && details.count <= 300 && parsedPrice != nil
            && !isSaving && locationProblem == nil
    }

    var body: some View {
        NavigationStack {
            Form {
                if let restaurantID, let restaurant = appState.restaurant(id: restaurantID) {
                    Section {
                        LabeledContent("Restaurant", value: restaurant.name)
                    }
                }

                Section("Dish") {
                    TextField("Name (required)", text: $name)
                        .textInputAutocapitalization(.words)
                    TextField("Description (optional)", text: $details, axis: .vertical)
                        .lineLimit(2...6)
                }

                Section {
                    TextField("Price (optional)", text: $priceText)
                        .keyboardType(.decimalPad)
                } footer: {
                    if parsedPrice == nil {
                        Text("Enter a price like 12.50, or leave it blank.").foregroundStyle(.red)
                    }
                }

                if let locationProblem {
                    Section {
                        Label(locationProblem, systemImage: "location.slash")
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Dish" : "Add Dish")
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
                            .disabled(!canSave)
                    }
                }
            }
            .interactiveDismissDisabled(isSaving)
            // "Did you mean…?" when a similar dish already exists here.
            .confirmationDialog("Did you mean…?",
                                isPresented: Binding(get: { !similar.isEmpty },
                                                     set: { if !$0 { similar = [] } }),
                                titleVisibility: .visible) {
                ForEach(similar) { match in
                    Button("Open \(match.name)") { open(match) }
                }
                Button("Add \(trimmedName) Anyway") {
                    skipSimilarCheck = true
                    Task { await save() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This restaurant already has a dish with a similar name. Review that one instead of adding a duplicate?")
            }
            .onAppear(perform: loadExisting)
        }
    }

    /// Pre-fill the fields once when editing.
    /// Closes the form and opens the existing dish instead.
    private func open(_ match: SimilarDish) {
        dismiss()
        appState.explorePath.append(.dish(match.id))
        appState.selectedDishID = match.id
    }

    private func loadExisting() {
        guard !didLoad else { return }
        didLoad = true
        if case .edit(let dishID) = target, let dish = appState.dish(id: dishID) {
            name = dish.name
            details = dish.details
            priceText = dish.price.map { String(format: "%.2f", $0) } ?? ""
        }
    }

    private func save() async {
        guard let price = parsedPrice, let restaurantID else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        let cleanDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            switch target {
            case .add:
                if !skipSimilarCheck {
                    let matches = try await appState.similarDishes(restaurantID: restaurantID, name: trimmedName)
                    if !matches.isEmpty {
                        similar = matches // shows the "Did you mean…?" dialog
                        return
                    }
                }
                let newID = try await appState.addDish(restaurantID: restaurantID, name: trimmedName,
                                                       details: cleanDetails, price: price)
                // Open the new dish so the user can review it right away.
                appState.explorePath.append(.dish(newID))
                appState.selectedDishID = newID
            case .edit(let dishID):
                try await appState.updateDish(id: dishID, name: trimmedName,
                                              details: cleanDetails, price: price)
            }
            dismiss()
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }
}

#Preview("Add") {
    Text("Restaurant")
        .sheet(isPresented: .constant(true)) {
            DishFormView(target: .add(restaurantID: "r1"))
        }
        .environment(AppState.preview)
}

#Preview("Edit") {
    Text("Dish")
        .sheet(isPresented: .constant(true)) {
            DishFormView(target: .edit(dishID: "d1"))
        }
        .environment(AppState.preview)
}
