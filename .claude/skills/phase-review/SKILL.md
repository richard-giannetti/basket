---
name: phase-review
description: Review a finished phase against the PRD acceptance criteria before stopping for device testing. Use at the end of every phase, before writing the device checklist.
---

# Phase review

1. Re-read the phase row in docs/07-build-plan.md and the user stories it covers in
   docs/03-user-stories-scope.md (Must items only unless the phase says otherwise).
2. Run `scripts/build.sh`, `scripts/test.sh`, and (if functions/rules changed)
   `scripts/firebase-test.sh`. All must be green with zero warnings in our code.
3. Launch the `code-reviewer` subagent on the phase diff (`git diff <phase-start-tag>..HEAD`)
   with the list of acceptance criteria. Fix every real issue it finds.
4. Make a table: criterion → met / partly / not met → evidence (test name, screenshot, file).
   Anything not met is either fixed now or written in PROGRESS.md as a known gap with a reason.
5. Check: no secrets in git (`git ls-files | grep -Ei 'GoogleService|\.p8|\.env'` is empty).
6. Tag the commit `phase-N-done`, then use `device-test-checklist` and `session-handoff`.
