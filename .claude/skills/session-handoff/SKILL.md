---
name: session-handoff
description: Update PROGRESS.md and commit so the next session can pick up cold. Use before every stop - end of phase, waiting on Richard, or end of session.
---

# Session handoff

1. Rewrite `PROGRESS.md` (one page max) with these headings:
   - **Current phase** and its status (in progress / waiting for Richard's test / done).
   - **Done** — short bullets of what works now (latest first, prune old detail).
   - **Waiting on Richard** — exactly what he needs to do, if anything.
   - **Next steps** — the next 3–5 concrete tasks.
   - **Known gaps / decisions** — anything deferred or chosen differently from the PRD, and why.
   - **Identifiers** — bundle ID, Team ID, Firebase project id (no secrets).
2. `git add -A && git commit` with a clear message.
3. Tell Richard in 1–2 plain sentences where things stand.
