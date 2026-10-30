---
name: fix-build-errors
description: Diagnose and fix Swift/Xcode build errors and warnings in Basket. Use when scripts/build.sh or scripts/test.sh reports BUILD FAILED, TESTS FAILED, or any warning in our code.
---

# Fix build errors

1. Get the issue list with `scripts/build.sh` (or `build-runner` agent). Never read whole logs;
   if you need context, `grep -n -B2 -A8 '<file>:<line>' build/build.log`.
2. Fix the **first** error first — later errors are often caused by it. Rebuild after each fix.
3. Common causes in this project:
   - New file not in project → run `xcodegen generate` (scripts do it automatically).
   - Swift 6 concurrency: mark UI types `@MainActor`; make models `Sendable`; use
     `nonisolated` for pure helpers; avoid capturing non-Sendable state in `Task {}`.
   - Missing Firebase product → add it to the target's `dependencies` in `project.yml`.
   - Entitlement/signing errors → check `DEVELOPMENT_TEAM` and that the capability is allowed by
     the team type (Personal Team cannot use Push, Sign in with Apple, App Groups on device).
   - `Package resolution failed` → `xcodebuild -resolvePackageDependencies -project Basket.xcodeproj`.
4. Warnings in our code are bugs: fix them. Ignore warnings under `SourcePackages/`.
5. Never silence an error by deleting functionality, disabling strict concurrency, or adding
   `try!`/force-unwraps. If stuck after 3 attempts, ask the `researcher` agent.
6. When green, commit (house rule 5).
