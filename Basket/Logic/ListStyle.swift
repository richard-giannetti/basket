import SwiftUI

/// Soft list colours and icons (design-system skill).
enum ListStyle {
    static let colors = ["#E8806A", "#F2B36B", "#8DB596", "#7FAED6", "#A99BD4", "#E39AB1", "#C9B08A", "#8A9BA8"]
    static let icons = ["cart", "basket", "cross.case", "house", "gift", "leaf", "birthday.cake",
                        "stroller", "pawprint", "wineglass", "sofa", "bag"]
}

extension Color {
    /// "#RRGGBB" → Color; falls back to grey for anything unexpected.
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let value = UInt64(cleaned, radix: 16) ?? 0x8A9BA8
        self.init(.sRGB,
                  red: Double((value >> 16) & 0xFF) / 255,
                  green: Double((value >> 8) & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }
}
