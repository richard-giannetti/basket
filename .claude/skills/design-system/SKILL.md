---
name: design-system
description: Basket's visual design tokens and SwiftUI patterns (warm cream palette, New York serif titles, list colours, motion, haptics, copy tone). Use when building or reviewing any screen, widget, or empty state.
---

# Basket design system

Calm and warm, never a utilitarian checklist (docs/04-functional-requirements.md). Take Together's
mood, never its assets.

## Tokens (live in `Basket/DesignSystem/Theme.swift`; widgets reuse via `Shared/`)
- Background: cream `#FAEFE6` light / warm charcoal `#1E1A17` dark. Card: `#FFF8F2` / `#2A2420`.
- Text: primary `#2B2420` / `#F5EDE6`; secondary 60% opacity.
- List accent colours (soft): tomato `#E8806A`, apricot `#F2B36B`, sage `#8DB596`, sky `#7FAED6`,
  lavender `#A99BD4`, rose `#E39AB1`, sand `#C9B08A`, slate `#8A9BA8`.
- Always define colours as asset-catalog colour sets with Any + Dark appearances.
- Spacing: 4/8/12/16/24/32. Corner radius: cards 20, rows 14, chips 10.

## Type
- Screen titles, list names: `.font(.system(.largeTitle, design: .serif))` (New York).
- Items, controls: default SF Pro, Dynamic Type styles only (`.body`, `.subheadline`), never fixed sizes.
- Quantity/note: `.subheadline` + `.secondary`.

## Motion and feel
- `.animation(.spring(duration: 0.35, bounce: 0.2), value:)` for list changes.
- `.sensoryFeedback(.impact(weight: .light), trigger:)` on tick. No confetti, no loud badges.

## Copy
- Short and friendly, never naggy. Empty list: "All done — nice." All strings in
  `Localizable.xcstrings`.

## Accessibility (non-negotiable)
- 44×44 pt minimum tap targets; VoiceOver label on every icon button; test at XXL Dynamic Type
  and in dark mode before calling a screen done.
