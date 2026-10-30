import Foundation

/// Widget taps that couldn't reach the server (offline). The app retries them on next launch.
enum PendingWrites {
    struct MarkBought: Codable, Equatable, Sendable {
        var householdId: String
        var listId: String
        var itemId: String
    }

    private static let key = "pendingMarkBought"

    static func add(_ write: MarkBought) {
        var all = load()
        guard !all.contains(write) else { return }
        all.append(write)
        AppGroup.defaults?.set(try? JSONEncoder().encode(all), forKey: key)
    }

    static func load() -> [MarkBought] {
        guard let data = AppGroup.defaults?.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([MarkBought].self, from: data)) ?? []
    }

    static func take() -> [MarkBought] {
        let all = load()
        AppGroup.defaults?.removeObject(forKey: key)
        return all
    }
}
