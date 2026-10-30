import SwiftUI

/// Sticky add field (US-5): stays focused after each add; catalog suggestions while typing (US-13).
struct AddItemBar: View {
    let store: HouseholdStore
    let model: ListDetailModel
    @Binding var showCatalog: Bool
    let onResult: (ListDetailModel.AddResult) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.s) {
            let suggestions = store.suggestions(for: text)
            if !suggestions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Spacing.s) {
                        ForEach(suggestions) { tile in
                            Button {
                                model.tap(tile)
                                text = ""
                            } label: {
                                Text("\(tile.emoji) \(tile.name)")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)
                                    .padding(.horizontal, Theme.Spacing.m)
                                    .frame(minHeight: 36)
                                    .background(Capsule().fill(Theme.card))
                            }
                            .buttonStyle(.plain)
                            .frame(minHeight: 44)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.m)
                }
            }

            HStack(spacing: Theme.Spacing.s) {
                Button { showCatalog = true } label: {
                    Image(systemName: "square.grid.2x2")
                        .font(.title3)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Add from catalog")

                TextField("Add an item", text: $text)
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(submit)
                    .padding(.horizontal, Theme.Spacing.l)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(Theme.card))

                if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(action: submit) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Add")
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.s)
        }
        .padding(.top, Theme.Spacing.s)
        .background(.bar)
        .animation(.spring(duration: 0.25, bounce: 0.2), value: text.isEmpty)
    }

    private func submit() {
        let result = model.add(text: text)
        if result == .added { text = "" }
        onResult(result)
        // Keep the keyboard up so several items can be typed in a row.
        focused = true
    }
}
