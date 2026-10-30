import FirebaseFirestore
import Foundation
import Observation

/// Live copy of the household's lists, unbought counts, categories and emoji catalog.
/// All writes are optimistic: they show instantly and sync when there's a connection (US-10).
@MainActor
@Observable
final class HouseholdStore {
    let householdId: String
    let uid: String

    private(set) var lists: [ShoppingList] = []
    private(set) var listsLoaded = false
    private(set) var unboughtCounts: [String: Int] = [:]
    /// Newest unbought items per list, for the widget snapshot.
    @ObservationIgnored private var widgetItems: [String: [WidgetSnapshot.Item]] = [:]
    private(set) var categories: [Category] = []
    private(set) var catalog: [CatalogItem] = []
    /// Short message shown on the lists screen, e.g. when the partner deletes an open list.
    var notice: String?

    @ObservationIgnored private var listeners: [ListenerRegistration] = []
    @ObservationIgnored private var countListeners: [String: ListenerRegistration] = [:]
    @ObservationIgnored private var catalogRequested = false

    init(householdId: String, uid: String) {
        self.householdId = householdId
        self.uid = uid
    }

    private var root: DocumentReference { Firestore.firestore().document("households/\(householdId)") }
    func listRef(_ listId: String) -> DocumentReference { root.collection("lists").document(listId) }

    // MARK: - Listening

    func start() {
        guard listeners.isEmpty else { return }
        listeners.append(root.collection("lists").addSnapshotListener { [weak self] snapshot, _ in
            guard let snapshot else { return }
            let lists = snapshot.decoded(ShoppingList.self, id: \.id)
                .sorted { ($0.sortIndex, $0.name) < ($1.sortIndex, $1.name) }
            Task { @MainActor in self?.listsChanged(lists) }
        })
        listeners.append(root.collection("categories").addSnapshotListener { [weak self] snapshot, _ in
            guard let snapshot else { return }
            let categories = snapshot.decoded(Category.self, id: \.id).sorted { $0.sortIndex < $1.sortIndex }
            Task { @MainActor in self?.categories = categories }
        })
        listeners.append(root.collection("catalog").addSnapshotListener { [weak self] snapshot, _ in
            guard let snapshot else { return }
            let catalog = snapshot.decoded(CatalogItem.self, id: \.id)
            Task { @MainActor in self?.catalog = catalog }
        })
    }

    func stop() {
        listeners.forEach { $0.remove() }
        listeners = []
        countListeners.values.forEach { $0.remove() }
        countListeners = [:]
    }

    /// Households made before the catalog existed get it filled in once.
    func ensureCatalog(household: Household) {
        guard !catalogRequested, (household.catalogVersion ?? 0) < Household.currentCatalogVersion else { return }
        catalogRequested = true
        Task { try? await HouseholdService.ensureCatalog() }
    }

    private func syncWidget() {
        WidgetSync.write(householdId: householdId, lists: lists, counts: unboughtCounts, items: widgetItems)
    }

    private func listsChanged(_ newLists: [ShoppingList]) {
        lists = newLists
        listsLoaded = true
        syncWidget()
        let ids = Set(newLists.map(\.id))
        for (id, listener) in countListeners where !ids.contains(id) {
            listener.remove()
            countListeners[id] = nil
            unboughtCounts[id] = nil
        }
        for id in ids where countListeners[id] == nil {
            countListeners[id] = listRef(id).collection("items").whereField("isBought", isEqualTo: false)
                .addSnapshotListener { [weak self] snapshot, _ in
                    guard let snapshot else { return }
                    let items = snapshot.decoded(Item.self, id: \.id)
                        .sorted { ($0.addedAt ?? .distantFuture) > ($1.addedAt ?? .distantFuture) }
                        .prefix(WidgetSnapshot.maxItems)
                        .map { WidgetSnapshot.Item(id: $0.id, name: $0.name, emoji: $0.emoji ?? "🛒", detail: $0.detail) }
                    Task { @MainActor in
                        self?.unboughtCounts[id] = snapshot.count
                        self?.widgetItems[id] = items
                        self?.syncWidget()
                    }
                }
        }
    }

    // MARK: - Lists (US-4)

    func list(_ id: String) -> ShoppingList? { lists.first { $0.id == id } }

    @discardableResult
    func createList(name: String, iconSymbol: String, colorHex: String) -> String {
        let ref = root.collection("lists").document()
        ref.setData([
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "iconSymbol": iconSymbol,
            "colorHex": colorHex,
            "sortIndex": (lists.map(\.sortIndex).max() ?? -1) + 1,
            "createdBy": uid,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
        ])
        return ref.documentID
    }

    func updateList(_ id: String, name: String, iconSymbol: String, colorHex: String) {
        listRef(id).updateData([
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "iconSymbol": iconSymbol,
            "colorHex": colorHex,
            "updatedAt": FieldValue.serverTimestamp(),
        ])
    }

    /// Deletes the list and every item on it.
    func deleteList(_ id: String) {
        let ref = listRef(id)
        lists.removeAll { $0.id == id }
        ref.collection("items").getDocuments { snapshot, _ in
            let batch = Firestore.firestore().batch()
            snapshot?.documents.forEach { batch.deleteDocument($0.reference) }
            batch.deleteDocument(ref)
            batch.commit()
        }
    }

    func moveLists(from source: IndexSet, to destination: Int) {
        var reordered = lists
        reordered.move(fromOffsets: source, toOffset: destination)
        lists = reordered
        let batch = Firestore.firestore().batch()
        for (index, list) in reordered.enumerated() where list.sortIndex != Double(index) {
            batch.updateData(["sortIndex": Double(index)], forDocument: listRef(list.id))
        }
        batch.commit()
    }

    // MARK: - Catalog (US-24 / US-27)

    var visibleCategories: [Category] { categories.filter { $0.hidden != true } }

    func category(_ id: String?) -> Category? {
        guard let id else { return nil }
        return categories.first { $0.id == id }
    }

    func catalogItem(_ id: String?) -> CatalogItem? {
        guard let id else { return nil }
        return catalog.first { $0.id == id }
    }

    func catalogItem(named name: String) -> CatalogItem? {
        let key = ItemRules.normalizedName(name)
        return catalog.first { $0.name.lowercased() == key }
    }

    /// Up to `limit` visible tiles whose name contains the text (2+ letters), best matches first.
    func suggestions(for text: String, limit: Int = 5) -> [CatalogItem] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard query.count >= 2 else { return [] }
        return catalog
            .filter { $0.hidden != true && $0.name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            .sorted { lhs, rhs in
                let l = lhs.name.lowercased().hasPrefix(query.lowercased())
                let r = rhs.name.lowercased().hasPrefix(query.lowercased())
                if l != r { return l }
                return (lhs.purchaseCount ?? 0, rhs.name) > (rhs.purchaseCount ?? 0, lhs.name)
            }
            .prefix(limit)
            .map { $0 }
    }

    /// The household's 12 most-bought tiles.
    var frequent: [CatalogItem] {
        catalog.filter { ($0.purchaseCount ?? 0) > 0 && $0.hidden != true }
            .sorted { ($0.purchaseCount ?? 0, $0.lastPurchasedAt ?? .distantPast) > ($1.purchaseCount ?? 0, $1.lastPurchasedAt ?? .distantPast) }
            .prefix(12)
            .map { $0 }
    }

    /// Creates a custom tile for a typed item that isn't in the catalog (US-24).
    func addCustomCatalogItem(name: String, emoji: String, categoryId: String) -> CatalogItem {
        let id = "custom-" + ItemRules.normalizedName(name)
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: "-")
        let item = CatalogItem(id: id, name: name, emoji: emoji, categoryId: categoryId,
                               purchaseCount: 0, hidden: false, custom: true)
        root.collection("catalog").document(id).setData([
            "name": name, "emoji": emoji, "categoryId": categoryId,
            "purchaseCount": 0, "hidden": false, "custom": true,
        ], merge: true)
        return item
    }

    func setCatalogHidden(_ id: String, hidden: Bool) {
        root.collection("catalog").document(id).updateData(["hidden": hidden])
    }

    /// Remembers size/stage/brand so the right one is bought next time (US-27).
    func rememberVariant(_ catalogItemId: String?, note: String?) {
        guard let catalogItemId else { return }
        let value = note?.trimmingCharacters(in: .whitespaces) ?? ""
        root.collection("catalog").document(catalogItemId)
            .setData(["variant": value.isEmpty ? FieldValue.delete() : value], merge: true)
    }

    func recordPurchase(_ catalogItemId: String?, delta: Int64 = 1) {
        guard let catalogItemId else { return }
        var data: [String: Any] = ["purchaseCount": FieldValue.increment(delta)]
        if delta > 0 { data["lastPurchasedAt"] = FieldValue.serverTimestamp() }
        root.collection("catalog").document(catalogItemId).setData(data, merge: true)
    }

    func rememberRestockDays(_ catalogItemId: String?, days: Int?) {
        guard let catalogItemId else { return }
        root.collection("catalog").document(catalogItemId)
            .setData(["defaultRestockDays": days.map { $0 as Any } ?? FieldValue.delete()], merge: true)
    }
}
