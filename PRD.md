# Basket — PRD index

Family shopping list iOS app for a two-person household (Oct 8, 2026 · Richard Giannetti).
The full PRD is split into one file per section under `docs/`. Read only the sections a task needs.

| Section | File | Read it when… |
| --- | --- | --- |
| 1. Summary and goals | [docs/01-summary-goals.md](docs/01-summary-goals.md) | You need the why, goals, non-goals, metrics |
| 2. Key decisions | [docs/02-decisions.md](docs/02-decisions.md) | Questioning stack choices (SwiftUI, Firebase, Sign in with Apple) |
| 3. User stories and scope | [docs/03-user-stories-scope.md](docs/03-user-stories-scope.md) | Implementing or reviewing any feature (US-1…US-28, MoSCoW) |
| 4. Functional requirements | [docs/04-functional-requirements.md](docs/04-functional-requirements.md) | Building screens, design, sync/notification rules, widgets, catalog, restock |
| 5. Technical architecture | [docs/05-architecture.md](docs/05-architecture.md) | Data model, security rules, Cloud Functions, project structure |
| 6. Non-functional and App Store | [docs/06-nonfunctional-appstore.md](docs/06-nonfunctional-appstore.md) | Performance, accessibility, privacy, release checklist |
| 7. Build plan | [docs/07-build-plan.md](docs/07-build-plan.md) | Starting or finishing a phase (0 → 5) |
| 8. Risks and decisions | [docs/08-risks-decisions.md](docs/08-risks-decisions.md) | Edge cases; final decisions of 30 Oct 2026 |

## Decisions that override earlier text (30 Oct 2026, see section 8)

- Working name **Basket**; display name lives in one place.
- English only, but every string goes in `Localizable.xcstrings`.
- Exactly 2 members per household, enforced in rules and join flow; `memberIds` stays an array.
- TestFlight internal testing only in v1 — App Store submission and listing assets are deferred.
- Notifications on by default; 60 s grouping is a Must; adds and buys toggle separately.

## Implementation notes (added during build)

- Cloud Functions use **Node 22** (Node 20, named in section 5, reached end of life in April 2026).
