---
name: device-test-checklist
description: Write the short iPhone test checklist Richard runs at the end of each phase. Use when a phase is complete and reviewed.
---

# Device test checklist

Richard is not technical. Write for him, not for a developer.

- Start with one sentence: what this phase added, in plain English.
- For now Richard tests in the Simulator panel (see CLAUDE.md rule 4): launch the latest build
  there yourself with the iOS Simulator tool, and write steps as "in the simulator on the right…".
  Once he moves to his iPhone, use the device steps below.
- Then "How to get the new version on your iPhone" — numbered click-by-click steps (or "nothing
  to do, I installed it" if done via cable).
- Then the checklist: 5–10 items, each a single action + what he should see. Example:
  `[ ] Open Basket on your phone → you see a cream screen with "Basket" at the top.`
- Two-phone tests say which phone does what ("On your phone… then on your partner's phone…").
- Include at least one "bad path" check (wrong code, airplane mode, etc.) when relevant.
- End with: "Reply **works** if everything passed, or tell me which number failed and what you saw."
- Do not start the next phase until he says it works (house rule 4).
