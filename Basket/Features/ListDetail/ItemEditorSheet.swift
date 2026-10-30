import SwiftUI

/// Tap a row: change name, quantity, note (size/stage/brand), emoji, category; or delete.
struct ItemEditorSheet: View {
    let item: Item
    let store: HouseholdStore
    let model: ListDetailModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var quantity = ""
    @State private var note = ""
    @State private var emoji = ""
    @State private var categoryId = Category.otherId

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("🛒", text: $emoji)
                            .font(.largeTitle)
                            .frame(width: 56)
                            .multilineTextAlignment(.center)
                            .onChange(of: emoji) { if emoji.count > 1 { emoji = String(emoji.suffix(1)) } }
                            .accessibilityLabel("Emoji")
                        TextField("Name", text: $name)
                            .font(.title3)
                    }
                }
                Section {
                    TextField("Quantity (e.g. 2, 500 g)", text: $quantity)
                    TextField("Note (size, stage, brand…)", text: $note)
                } footer: {
                    if item.catalogItemId != nil {
                        Text("The note is remembered for next time.")
                    }
                }
                Section {
                    Picker("Category", selection: $categoryId) {
                        ForEach(store.visibleCategories) { category in
                            Text("\(category.emoji) \(category.name)").tag(category.id)
                        }
                    }
                }
                Section {
                    Button("Delete item", role: .destructive) {
                        model.delete(item)
                        dismiss()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Edit item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.update(item, name: name, quantity: quantity, note: note, emoji: emoji, categoryId: categoryId)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                name = item.name
                quantity = item.quantity ?? ""
                note = item.note ?? ""
                emoji = item.emoji ?? ""
                categoryId = item.categoryId ?? Category.otherId
            }
        }
        .presentationDetents([.medium, .large])
    }
}
