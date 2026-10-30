import SwiftUI

/// Design tokens (see the design-system skill). Colours live in Assets.xcassets with
/// light and dark appearances.
enum Theme {
    static let background = Color("Background")
    static let card = Color("Card")
    static let textPrimary = Color("TextPrimary")

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let card: CGFloat = 20
        static let row: CGFloat = 14
        static let chip: CGFloat = 10
    }

    /// Serif (New York) for screen titles and list names.
    static func titleFont(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .semibold)
    }
}
