import SwiftUI

// Screen 6: Add / Edit Dish. Creates, updates, or deletes a Dish.
struct DishFormView: View {
    let dish: Dish?   // nil = adding a new dish
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var description: String
    @State private var price: String

    // A custom initializer (constructor) so the fields start with the dish's values when editing.
    // `_name` is the State wrapper behind `name`; this is how you give @State a starting value in init.
    init(dish: Dish?) {
        self.dish = dish
        // `dish?.name ?? ""` = the dish's name, or "" if dish is nil (like ?. and ?? in C# / JS).
        _name = State(initialValue: dish?.name ?? "")
        _description = State(initialValue: dish?.description ?? "")
        _price = State(initialValue: dish?.price?.formatted() ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Description (optional)", text: $description)
                TextField("Price (optional)", text: $price)
                    .keyboardType(.decimalPad)

                if dish != nil {
                    // role: .destructive makes the button red.
                    Button("Delete Dish", role: .destructive) {
                        dismiss()   // placeholder: nothing is deleted yet
                    }
                }
            }
            .navigationTitle(dish == nil ? "Add Dish" : "Edit Dish")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { dismiss() }   // placeholder: nothing is saved yet
                }
            }
        }
    }
}

#Preview {
    DishFormView(dish: nil)
}
