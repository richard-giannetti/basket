import AppIntents
import OSLog
import WidgetKit

/// A list the widget can show (picked when editing the widget).
struct ListEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "List")
    static let defaultQuery = ListQuery()

    var id: String
    var name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct ListQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ListEntity] {
        all().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [ListEntity] { all() }

    func defaultResult() async -> ListEntity? { all().first }

    private func all() -> [ListEntity] {
        (SnapshotStore.load()?.lists ?? []).map { ListEntity(id: $0.id, name: $0.name) }
    }
}

/// Widget configuration: which list to show.
struct SelectListIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose list"
    static let description = IntentDescription("Pick which list this widget shows.")

    @Parameter(title: "List")
    var list: ListEntity?

    init() {}
    init(list: ListEntity?) { self.list = list }
}

/// Tap-to-tick from the widget (US-18). Shows the tick at once, then writes to Firestore; if
/// offline, the write is queued and the app sends it next time it opens.
struct MarkBoughtIntent: AppIntent {
    static let title: LocalizedStringResource = "Mark bought"
    static let isDiscoverable = false

    @Parameter(title: "Household") var householdId: String
    @Parameter(title: "List") var listId: String
    @Parameter(title: "Item") var itemId: String

    init() {}
    init(householdId: String, listId: String, itemId: String) {
        self.householdId = householdId
        self.listId = listId
        self.itemId = itemId
    }

    func perform() async throws -> some IntentResult {
        SnapshotStore.update { $0.removeItem(itemId, from: listId) }
        WidgetCenter.shared.reloadAllTimelines()
        do {
            try await FirestoreREST.markBought(householdId: householdId, listId: listId, itemId: itemId)
        } catch {
            Logger(subsystem: "com.richardgiannetti.basket", category: "widget")
                .error("Mark bought failed, queued: \(String(describing: error), privacy: .public)")
            PendingWrites.add(.init(householdId: householdId, listId: listId, itemId: itemId))
        }
        return .result()
    }
}
