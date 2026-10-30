import SwiftUI

/// One list (US-5, US-6, US-11, US-25): sticky add bar, To buy grouped by shop section,
/// Coming back, and a collapsed Bought section.
struct ListDetailView: View {
    let listId: String
    let store: HouseholdStore
    @Environment(AppSession.self) private var session
    @State private var model: ListDetailModel
    @State private var showBought = false
    @State private var showCatalog = false
    @State private var editingItem: Item?
    @State private var editingList: ListEditorSheet.Mode?
    @State private var confirmClear = false
    @State private var confirmDelete = false
    @State private var justBought: Item?
    @State private var notice: String?
    @State private var tickCount = 0

    init(listId: String, store: HouseholdStore) {
        self.listId = listId
        self.store = store
        _model = State(initialValue: ListDetailModel(listId: listId, store: store))
    }

    private var list: ShoppingList? { store.list(listId) }

    var body: some View {
        let sections = model.sections
        List {
            if model.loaded && sections.toBuyCount == 0 {
                EmptyListRow()
            }

            ForEach(sections.toBuy) { group in
                Section {
                    ForEach(group.items) { item in row(item) }
                } header: {
                    SectionHeader(text: "\(group.category?.emoji ?? "🛒") \(group.category?.name ?? String(localized: "Other"))")
                }
            }

            if !sections.comingBack.isEmpty {
                Section {
                    ForEach(sections.comingBack) { item in row(item) }
                } header: {
                    SectionHeader(text: String(localized: "🔁 Coming back"))
                }
            }

            if !sections.bought.isEmpty {
                Section {
                    if showBought {
                        ForEach(sections.bought) { item in row(item) }
                    }
                } header: {
                    Button {
                        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { showBought.toggle() }
                    } label: {
                        HStack {
                            SectionHeader(text: String(localized: "Bought (\(sections.bought.count))"))
                            Spacer()
                            Image(systemName: showBought ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary.opacity(0.5))
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(showBought ? "Hides bought items" : "Shows bought items")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .animation(.spring(duration: 0.35, bounce: 0.2), value: model.items)
        .sensoryFeedback(.impact(weight: .light), trigger: tickCount)
        .navigationTitle(list?.name ?? "")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Clear bought", systemImage: "checkmark.circle.badge.xmark") { confirmClear = true }
                        .disabled(sections.bought.isEmpty)
                    if let list {
                        Button("Edit list", systemImage: "pencil") { editingList = .edit(list) }
                    }
                    let muted = session.user?.mutedListIds?.contains(listId) ?? false
                    Button(muted ? "Unmute notifications" : "Mute notifications",
                           systemImage: muted ? "bell" : "bell.slash") {
                        session.setListMuted(listId, muted: !muted)
                    }
                    #if DEBUG
                    if FirebaseBootstrap.usesEmulator && !sections.comingBack.isEmpty {
                        Button("Test: bring back now", systemImage: "clock.arrow.circlepath") {
                            model.makeComingBackDueNow()
                        }
                    }
                    #endif
                    Button("Delete list", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("List options")
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Theme.Spacing.s) {
                if let notice {
                    NoticeCapsule(text: notice)
                }
                if let justBought {
                    BoughtBar(item: justBought,
                              preselected: store.catalogItem(justBought.catalogItemId)?.defaultRestockDays,
                              onUndo: { undo(justBought) },
                              onRestock: { days in
                                  model.setRestock(justBought, days: days)
                                  withAnimation { self.justBought = nil }
                              })
                    .id(justBought.id)
                }
                AddItemBar(store: store, model: model, showCatalog: $showCatalog, onResult: show)
            }
            .animation(.spring(duration: 0.35, bounce: 0.2), value: justBought?.id)
            .animation(.spring(duration: 0.35, bounce: 0.2), value: notice)
        }
        .sheet(isPresented: $showCatalog) {
            CatalogSheet(store: store, model: model).tint(Theme.accent)
        }
        .sheet(item: $editingItem) { item in
            ItemEditorSheet(item: item, store: store, model: model).tint(Theme.accent)
        }
        .sheet(item: $editingList) { mode in
            ListEditorSheet(mode: mode, store: store).tint(Theme.accent)
        }
        .confirmationDialog("Clear bought items?", isPresented: $confirmClear, titleVisibility: .visible) {
            Button("Clear \(sections.bought.count) items", role: .destructive) { model.clearBought() }
        } message: {
            Text("Items coming back stay on the list.")
        }
        .confirmationDialog("Delete “\(list?.name ?? "")”?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete list and its items", role: .destructive) { store.deleteList(listId) }
        } message: {
            Text("This removes it for both of you.")
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
        .task(id: justBought?.id) {
            guard justBought != nil else { return }
            try? await Task.sleep(for: .seconds(BoughtBar.displaySeconds))
            withAnimation { justBought = nil }
        }
        .task(id: notice) {
            guard notice != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            withAnimation { notice = nil }
        }
    }

    private func row(_ item: Item) -> some View {
        ItemRow(item: item,
                addedByInitial: initial(of: item.addedBy),
                boughtByName: item.boughtBy.flatMap { session.household?.name(of: $0) },
                onToggle: { toggle(item) })
            .contentShape(Rectangle())
            .onTapGesture { editingItem = item }
            .swipeActions(edge: .trailing) {
                Button("Delete", systemImage: "trash", role: .destructive) { model.delete(item) }
            }
            .listRowBackground(Theme.card)
    }

    private func toggle(_ item: Item) {
        tickCount += 1
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            justBought = model.toggleBought(item)
        }
    }

    private func undo(_ item: Item) {
        model.undoBuy(item)
        withAnimation { justBought = nil }
    }

    private func show(_ result: ListDetailModel.AddResult) {
        if result == .duplicate {
            withAnimation { notice = String(localized: "Already on list") }
        }
    }

    private func initial(of uid: String) -> String? {
        guard uid != store.uid, let name = session.household?.name(of: uid) else { return nil }
        return String(name.prefix(1)).uppercased()
    }
}

private struct SectionHeader: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.textPrimary.opacity(0.7))
            .textCase(nil)
    }
}

private struct EmptyListRow: View {
    var body: some View {
        VStack(spacing: Theme.Spacing.s) {
            Text("All done — nice.")
                .font(Theme.titleFont(.title3))
                .foregroundStyle(Theme.textPrimary)
            Text("Type below or tap the grid to add from the catalog.")
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Spacing.xl)
        .listRowBackground(Color.clear)
    }
}
