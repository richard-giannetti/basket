import FirebaseFirestore

extension QuerySnapshot {
    /// Decodes every document, filling in its id; skips documents that don't decode.
    /// Pending server timestamps use the phone's estimate so new items sort correctly offline.
    func decoded<T: Decodable>(_ type: T.Type, id: WritableKeyPath<T, String>) -> [T] {
        documents.compactMap { doc in
            guard var value = try? doc.data(as: T.self, with: .estimate) else { return nil }
            value[keyPath: id] = doc.documentID
            return value
        }
    }
}
