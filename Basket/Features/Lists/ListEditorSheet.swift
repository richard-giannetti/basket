import SwiftUI

/// Create or edit a list: name, colour, icon.
struct ListEditorSheet: View {
    enum Mode: Identifiable {
        case create
        case edit(ShoppingList)

        var id: String {
            switch self {
            case .create: "create"
            case .edit(let list): list.id
            }
        }
    }

    let mode: Mode
    let store: HouseholdStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var colorHex = ListStyle.colors[2]
    @State private var icon = ListStyle.icons[0]
    @FocusState private var nameFocused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: Theme.Spacing.m) {
                        Image(systemName: icon)
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color(hex: colorHex)))
                            .accessibilityHidden(true)
                        TextField("List name", text: $name)
                            .font(Theme.titleFont(.title3))
                            .focused($nameFocused)
                            .submitLabel(.done)
                            .onSubmit(save)
                    }
                }
                Section("Colour") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8)) {
                        ForEach(ListStyle.colors, id: \.self) { hex in
                            Button { colorHex = hex } label: {
                                Circle().fill(Color(hex: hex))
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        if hex == colorHex {
                                            Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white)
                                        }
                                    }
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Colour \(ListStyle.colors.firstIndex(of: hex).map { $0 + 1 } ?? 0)")
                            .accessibilityAddTraits(hex == colorHex ? .isSelected : [])
                        }
                    }
                }
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                        ForEach(ListStyle.icons, id: \.self) { symbol in
                            Button { icon = symbol } label: {
                                Image(systemName: symbol)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .foregroundStyle(symbol == icon ? .white : Theme.textPrimary)
                                    .background(Circle().fill(symbol == icon ? Color(hex: colorHex) : .clear))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(symbol.replacingOccurrences(of: ".", with: " "))
                            .accessibilityAddTraits(symbol == icon ? .isSelected : [])
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(isCreate ? "New list" : "Edit list")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isCreate ? "Create" : "Save", action: save).disabled(trimmed.isEmpty)
                }
            }
            .onAppear(perform: load)
        }
    }

    private var isCreate: Bool {
        if case .create = mode { return true }
        return false
    }

    private func load() {
        if case .edit(let list) = mode {
            name = list.name
            colorHex = list.colorHex
            icon = list.iconSymbol
        } else {
            colorHex = ListStyle.colors[store.lists.count % ListStyle.colors.count]
            nameFocused = true
        }
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        switch mode {
        case .create: store.createList(name: String(trimmed.prefix(40)), iconSymbol: icon, colorHex: colorHex)
        case .edit(let list): store.updateList(list.id, name: String(trimmed.prefix(40)), iconSymbol: icon, colorHex: colorHex)
        }
        dismiss()
    }
}
