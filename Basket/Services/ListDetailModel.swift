import FirebaseFirestore
import Foundation
import Observation

/// Live items of one list plus every action on them. Writes are optimistic and use
/// client-made IDs, so offline taps never duplicate (US-10).
@MainActor
@Observable
final class ListDetailModel {
    enum AddResult: Equatable { case added, duplicate, empty }

    let listId: String
    private let store: HouseholdStore

    private(set) var items: [Item] = []
    private(set) var loaded = false
    @ObservationIgnored private var listener: ListenerRegistration?

    init(listId: String, store: HouseholdStore) {
        self.listId = listId
        self.store = store
    }

    var sections: ItemSections { ItemSections.build(items: items, categories: store.categories) }

    private var itemsRef: CollectionReference { store.listRef(listId).collection("items") }

    func start() {
        guard listener == nil else { return }
        listener = itemsRef.addSnapshotListener { [weak self] snapshot, _ in
            guard let snapshot else { return }
            let items = snapshot.decoded(Item.self, id: \.id)
            Task { @MainActor in
                guard let self else { return }
                self.items = items
                self.loaded = true
                self.bringBackDueItems(now: .now)
            }
        }
    }

    func stop() {
        listener?.remove()
        listener = nil
    }

    // MARK: - Adding (US-5, US-24)

    /// Adds typed text. Uses the matching catalog tile when there is one, otherwise makes a custom tile.
    func add(text: String) -> AddResult {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return .empty }
        if ItemRules.isDuplicate(name, in: items) { return .duplicate }
        let tile = store.catalogItem(named: name)
            ?? store.addCustomCatalogItem(name: name, emoji: EmojiSuggester.suggest(for: name),
                                          categoryId: Category.otherId)
        create(name: tile.custom == true ? name : tile.name, tile: tile, note: tile.variant)
        return .added
    }

    /// Tap a tile: add it, or +1 if it's already waiting on the list.
    func tap(_ tile: CatalogItem, note: String? = nil) {
        if let existing = unbought(matching: tile) {
            var data: [String: Any] = ["quantity": ItemRules.incrementQuantity(existing.quantity),
                                       "updatedAt": FieldValue.serverTimestamp()]
            if let note { data["note"] = note }
            itemsRef.document(existing.id).updateData(data)
            mutateLocally(existing.id) {
                $0.quantity = ItemRules.incrementQuantity(existing.quantity)
                if let note { $0.note = note }
            }
        } else {
            create(name: tile.name, tile: tile, note: note ?? tile.variant)
        }
        if let note { store.rememberVariant(tile.id, note: note) }
    }

    func isOnList(_ tile: CatalogItem) -> Bool { unbought(matching: tile) != nil }

    /// Applies a change to the on-screen copy right away, so quick repeated taps see it before
    /// the Firestore listener fires. The next snapshot replaces it with the stored truth.
    private func mutateLocally(_ id: String, _ change: (inout Item) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
    }

    private func unbought(matching tile: CatalogItem) -> Item? {
        items.first { !$0.isBought && ($0.catalogItemId == tile.id || $0.nameLower == tile.name.lowercased()) }
    }

    private func create(name: String, tile: CatalogItem?, note: String?) {
        let id = UUID().uuidString
        var data: [String: Any] = [
            "name": name,
            "nameLower": ItemRules.normalizedName(name),
            "isBought": false,
            "isRecurring": false,
            "emoji": tile?.emoji ?? EmojiSuggester.suggest(for: name),
            "categoryId": tile?.categoryId ?? Category.otherId,
            "addedBy": store.uid,
            "addedAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
        ]
        if let tile { data["catalogItemId"] = tile.id }
        if let note, !note.isEmpty { data["note"] = note }
        itemsRef.document(id).setData(data)
        items.append(Item(id: id, name: name, nameLower: ItemRules.normalizedName(name),
                          note: (note?.isEmpty ?? true) ? nil : note, isBought: false,
                          emoji: data["emoji"] as? String, categoryId: data["categoryId"] as? String,
                          catalogItemId: tile?.id, addedBy: store.uid))
    }

    // MARK: - Buying (US-6, US-25)

    /// Ticks or unticks. Returns the item when it was just marked bought (for the undo/restock bar).
    @discardableResult
    func toggleBought(_ item: Item) -> Item? {
        if item.isBought {
            undoBuy(item)
            return nil
        }
        itemsRef.document(item.id).updateData([
            "isBought": true,
            "boughtBy": store.uid,
            "boughtAt": FieldValue.serverTimestamp(),
            "restocked": FieldValue.delete(),
            "updatedAt": FieldValue.serverTimestamp(),
        ])
        store.recordPurchase(item.catalogItemId)
        mutateLocally(item.id) {
            $0.isBought = true
            $0.boughtBy = store.uid
            $0.boughtAt = .now
            $0.restocked = nil
        }
        return item
    }

    func undoBuy(_ item: Item) {
        itemsRef.document(item.id).updateData([
            "isBought": false,
            "boughtBy": FieldValue.delete(),
            "boughtAt": FieldValue.delete(),
            "restockAt": FieldValue.delete(),
            "restockDays": FieldValue.delete(),
            "updatedAt": FieldValue.serverTimestamp(),
        ])
        store.recordPurchase(item.catalogItemId, delta: -1)
        mutateLocally(item.id) {
            $0.isBought = false
            $0.boughtBy = nil
            $0.boughtAt = nil
            $0.restockAt = nil
            $0.restockDays = nil
        }
    }

    /// "Bring back in N days" — nil means no.
    func setRestock(_ item: Item, days: Int?) {
        if let days {
            itemsRef.document(item.id).updateData([
                "restockDays": days,
                "restockAt": Timestamp(date: RestockSchedule.date(days: days, from: .now)),
                "updatedAt": FieldValue.serverTimestamp(),
            ])
        } else {
            itemsRef.document(item.id).updateData([
                "restockDays": FieldValue.delete(),
                "restockAt": FieldValue.delete(),
                "updatedAt": FieldValue.serverTimestamp(),
            ])
        }
        store.rememberRestockDays(item.catalogItemId, days: days)
        mutateLocally(item.id) {
            $0.restockDays = days
            $0.restockAt = days.map { RestockSchedule.date(days: $0, from: .now) }
        }
    }

    /// The server sweeps hourly; the app also brings back due items as soon as it sees them.
    func bringBackDueItems(now: Date) {
        for item in RestockSchedule.dueItems(items, now: now) {
            if ItemRules.isDuplicate(item.name, in: items) {
                itemsRef.document(item.id).updateData(["restockAt": FieldValue.delete()])
            } else {
                itemsRef.document(item.id).updateData([
                    "isBought": false,
                    "restocked": true,
                    "restockAt": FieldValue.delete(),
                    "boughtBy": FieldValue.delete(),
                    "boughtAt": FieldValue.delete(),
                    "addedAt": FieldValue.serverTimestamp(),
                    "updatedAt": FieldValue.serverTimestamp(),
                ])
            }
        }
    }

    // MARK: - Editing

    func update(_ item: Item, name: String, quantity: String, note: String, emoji: String, categoryId: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        func optional(_ text: String) -> Any {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? FieldValue.delete() : t
        }
        itemsRef.document(item.id).updateData([
            "name": trimmedName,
            "nameLower": ItemRules.normalizedName(trimmedName),
            "quantity": optional(quantity),
            "note": optional(note),
            "emoji": emoji.isEmpty ? EmojiSuggester.suggest(for: trimmedName) : emoji,
            "categoryId": categoryId,
            "updatedAt": FieldValue.serverTimestamp(),
        ])
        if note != (item.note ?? "") { store.rememberVariant(item.catalogItemId, note: note) }
    }

    func delete(_ item: Item) {
        itemsRef.document(item.id).delete()
        items.removeAll { $0.id == item.id }
    }

    /// US-11: removes bought items. "Coming back" items are kept.
    func clearBought() {
        let batch = Firestore.firestore().batch()
        let bought = sections.bought
        for item in bought { batch.deleteDocument(itemsRef.document(item.id)) }
        batch.commit()
        let ids = Set(bought.map(\.id))
        items.removeAll { ids.contains($0.id) }
    }

    #if DEBUG
    /// Simulator testing: make every "Coming back" item due now.
    func makeComingBackDueNow() {
        for item in sections.comingBack {
            itemsRef.document(item.id).updateData(["restockAt": Timestamp(date: .now.addingTimeInterval(-60))])
        }
    }
    #endif
}
