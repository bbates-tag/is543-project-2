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

    private var canSave: Bool {
        (1...80).contains(trimmedName.count) && details.count <= 300 && parsedPrice != nil && !isSaving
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
            .onAppear(perform: loadExisting)
        }
    }

    /// Pre-fill the fields once when editing.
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
