import Foundation

/// Picks an emoji for a typed item that isn't in the catalog yet.
enum EmojiSuggester {
    private static let keywords: [(String, String)] = [
        ("milk", "🥛"), ("cheese", "🧀"), ("egg", "🥚"), ("bread", "🍞"), ("apple", "🍎"), ("banana", "🍌"),
        ("tomato", "🍅"), ("potato", "🥔"), ("onion", "🧅"), ("carrot", "🥕"), ("lemon", "🍋"), ("orange", "🍊"),
        ("berry", "🍓"), ("grape", "🍇"), ("melon", "🍈"), ("pepper", "🫑"), ("corn", "🌽"), ("salad", "🥗"),
        ("chicken", "🍗"), ("beef", "🥩"), ("pork", "🥩"), ("ham", "🍖"), ("fish", "🐟"), ("prawn", "🦐"),
        ("rice", "🍚"), ("pasta", "🍝"), ("pizza", "🍕"), ("soup", "🥣"), ("cake", "🍰"), ("cookie", "🍪"),
        ("chocolate", "🍫"), ("sweet", "🍬"), ("ice cream", "🍨"), ("coffee", "☕"), ("tea", "🍵"),
        ("juice", "🧃"), ("water", "💧"), ("wine", "🍷"), ("beer", "🍺"), ("oil", "🫒"), ("salt", "🧂"),
        ("nappy", "🧷"), ("nappies", "🧷"), ("diaper", "🧷"), ("baby", "👶"), ("formula", "🍼"),
        ("medicine", "💊"), ("pill", "💊"), ("vitamin", "💊"), ("plaster", "🩹"), ("soap", "🧼"),
        ("shampoo", "🧴"), ("cream", "🧴"), ("tooth", "🪥"), ("paper", "🧻"), ("tissue", "🤧"),
        ("battery", "🔋"), ("bulb", "💡"), ("gift", "🎁"), ("present", "🎁"), ("card", "💌"),
        ("candle", "🕯️"), ("flower", "💐"), ("dog", "🐶"), ("cat", "🐱"), ("pet", "🐾"),
    ]

    static func suggest(for name: String) -> String {
        let lower = name.lowercased()
        return keywords.first { lower.contains($0.0) }?.1 ?? "🛒"
    }
}
