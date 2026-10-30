import FirebaseAuth
import FirebaseFirestore
import Foundation

/// Item writes used outside the list screen (notification actions now, widgets and Siri later).
/// Same fields as ListDetailModel so partner sync and notifications behave identically.
enum ItemActions {
    private static func itemRef(_ householdId: String, _ listId: String, _ itemId: String) -> DocumentReference {
        Firestore.firestore().document("households/\(householdId)/lists/\(listId)/items/\(itemId)")
    }

    static func markBought(householdId: String, listId: String, itemId: String) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        try await itemRef(householdId, listId, itemId).updateData([
            "isBought": true,
            "boughtBy": uid,
            "boughtAt": FieldValue.serverTimestamp(),
            "restocked": FieldValue.delete(),
            "updatedAt": FieldValue.serverTimestamp(),
        ])
    }

    static func undoBought(householdId: String, listId: String, itemId: String) async throws {
        try await itemRef(householdId, listId, itemId).updateData([
            "isBought": false,
            "boughtBy": FieldValue.delete(),
            "boughtAt": FieldValue.delete(),
            "restockAt": FieldValue.delete(),
            "restockDays": FieldValue.delete(),
            "updatedAt": FieldValue.serverTimestamp(),
        ])
    }

    /// Adds typed text to a list unless the same name is already waiting there.
    static func add(name rawName: String, householdId: String, listId: String) async throws {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let uid = Auth.auth().currentUser?.uid else { return }
        let items = Firestore.firestore().collection("households/\(householdId)/lists/\(listId)/items")
        let existing = try await items.whereField("nameLower", isEqualTo: ItemRules.normalizedName(name))
            .whereField("isBought", isEqualTo: false).limit(to: 1).getDocuments()
        guard existing.isEmpty else { return }
        // Catalog ids are slugs of the name (functions/src/catalogSeed.ts), custom tiles "custom-<slug>".
        let catalog = Firestore.firestore().collection("households/\(householdId)/catalog")
        var tile: DocumentSnapshot?
        for id in [ItemRules.slug(name), "custom-" + ItemRules.slug(name)] {
            if let doc = try? await catalog.document(id).getDocument(), doc.exists { tile = doc; break }
        }
        var data: [String: Any] = [
            "name": name,
            "nameLower": ItemRules.normalizedName(name),
            "isBought": false,
            "isRecurring": false,
            "emoji": tile?.get("emoji") as? String ?? EmojiSuggester.suggest(for: name),
            "categoryId": tile?.get("categoryId") as? String ?? Category.otherId,
            "addedBy": uid,
            "addedAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
        ]
        if let tile { data["catalogItemId"] = tile.documentID }
        try await items.document(UUID().uuidString).setData(data)
    }

    /// Restock notice → "Snooze 2 days": items that just came back go back to Coming back.
    static func snoozeRestocked(householdId: String, listId: String, days: Int = 2) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        let items = Firestore.firestore().collection("households/\(householdId)/lists/\(listId)/items")
        let back = try await items.whereField("restocked", isEqualTo: true)
            .whereField("isBought", isEqualTo: false).getDocuments()
        let batch = Firestore.firestore().batch()
        let when = Timestamp(date: Date.now.addingTimeInterval(Double(days) * 86_400))
        for doc in back.documents {
            batch.updateData([
                "isBought": true, "boughtBy": uid, "restockAt": when,
                "restocked": FieldValue.delete(), "updatedAt": FieldValue.serverTimestamp(),
            ], forDocument: doc.reference)
        }
        try await batch.commit()
    }
}
