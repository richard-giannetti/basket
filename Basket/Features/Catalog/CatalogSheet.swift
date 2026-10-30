import SwiftUI

/// Tap-to-add emoji tiles grouped by family categories (US-24, US-27).
/// Tap = add, tap again = +1, long-press = add with a note or hide the tile.
struct CatalogSheet: View {
    let store: HouseholdStore
    let model: ListDetailModel
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var noteFor: CatalogItem?
    @State private var noteText = ""
    @State private var tapCount = 0

    private let columns = [GridItem(.adaptive(minimum: 84), spacing: Theme.Spacing.s)]

    private var query: String { search.trimmingCharacters(in: .whitespaces) }

    private func matches(_ tile: CatalogItem) -> Bool {
        tile.hidden != true &&
            (query.isEmpty || tile.name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.Spacing.l, pinnedViews: []) {
                    if query.isEmpty && !store.frequent.isEmpty {
                        section(title: String(localized: "⭐️ Frequent"), tiles: store.frequent)
                    }
                    ForEach(store.visibleCategories) { category in
                        let tiles = store.catalog.filter { $0.categoryId == category.id && matches($0) }
                            .sorted { $0.name < $1.name }
                        if !tiles.isEmpty {
                            section(title: "\(category.emoji) \(category.name)", tiles: tiles)
                        }
                    }
                    if !query.isEmpty && store.catalog.first(where: { $0.name.lowercased() == query.lowercased() }) == nil {
                        Button {
                            if model.add(text: query) == .added { search = "" }
                            tapCount += 1
                        } label: {
                            Label("Add “\(query)”", systemImage: "plus.circle.fill")
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(RoundedRectangle(cornerRadius: Theme.Radius.row).fill(Theme.card))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.tint)
                    }
                    if store.catalog.isEmpty {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                    }
                }
                .padding(Theme.Spacing.l)
            }
            .background(Theme.background.ignoresSafeArea())
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search or add new")
            .navigationTitle("Add items")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: tapCount)
            .alert("Add \(noteFor?.name ?? "") with a note", isPresented: noteBinding) {
                TextField("Size, stage, brand…", text: $noteText)
                Button("Cancel", role: .cancel) {}
                Button("Add") {
                    if let noteFor { model.tap(noteFor, note: noteText) }
                    tapCount += 1
                }
            }
        }
    }

    private var noteBinding: Binding<Bool> {
        Binding(get: { noteFor != nil }, set: { if !$0 { noteFor = nil } })
    }

    private func section(title: String, tiles: [CatalogItem]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary.opacity(0.7))
            LazyVGrid(columns: columns, spacing: Theme.Spacing.s) {
                ForEach(tiles) { tile in
                    CatalogTile(tile: tile, onList: model.isOnList(tile))
                        .onTapGesture {
                            model.tap(tile)
                            tapCount += 1
                        }
                        .contextMenu {
                            Button("Add with note…", systemImage: "note.text") {
                                noteText = tile.variant ?? ""
                                noteFor = tile
                            }
                            Button("Hide from catalog", systemImage: "eye.slash") {
                                store.setCatalogHidden(tile.id, hidden: true)
                            }
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Adds to the list")
                }
            }
        }
    }
}

private struct CatalogTile: View {
    let tile: CatalogItem
    let onList: Bool

    var body: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Text(tile.emoji).font(.largeTitle)
            Text(tile.name)
                .font(.caption)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .padding(Theme.Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.row, style: .continuous)
                .fill(Theme.card)
                .strokeBorder(onList ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 2)
        )
        .overlay(alignment: .topTrailing) {
            if onList {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.tint)
                    .background(Circle().fill(Theme.card))
                    .padding(4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(onList ? "\(tile.name), on the list" : tile.name)
        .animation(.spring(duration: 0.25, bounce: 0.3), value: onList)
    }
}
