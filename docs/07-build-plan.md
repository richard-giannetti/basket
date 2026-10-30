# 7. Build plan for Claude Code

Run Claude Code phase by phase, verifying each phase on a real iPhone before moving on. Claude Code writes the code; you do the steps that need your Apple/Google accounts (marked **YOU**).

### Before you start (YOU, \~1 hour)

1. Install the latest Xcode on your Mac, open it once, sign in with your Apple ID.
2. Enrol in the Apple Developer Program; wait for approval (can take 24–48 h).
3. Install Claude Code, Node 20, and the Firebase CLI (`npm i -g firebase-tools`).
4. Create a Firebase project (region europe-west1), upgrade to Blaze, set a 1 € budget alert.
5. In the Apple Developer portal create an APNs Auth Key (.p8) and upload it to Firebase → Project settings → Cloud Messaging.
6. Create an empty folder, put this PRD in it as `PRD.md` (export this doc as Markdown), run `git init`, then start Claude Code there.

### First prompt to paste into Claude Code

```
Read PRD.md fully. Create CLAUDE.md summarising the stack, folder
structure, conventions and the rule: "work one phase at a time, run
the build and tests after each change, and stop at the end of each
phase for me to test on device". Then propose a plan for Phase 1 only
and wait for my approval before writing code. Ask me for anything you
need that only I can do (bundle ID, team ID, GoogleService-Info.plist).
```

### Phases

| Phase | Deliverable | Done when |
| --- | --- | --- |
| 0. Scaffold | Xcode project, SPM Firebase packages, folder structure, `firebase init` (Firestore, Functions, Emulators), .gitignore | App builds and runs a blank screen on your iPhone |
| 1. Auth + household | Sign in with Apple, create household, `createInvite`, `joinHousehold`, security rules + rules tests | Partner's phone joins your household with a code |
| 2. Lists + items | Lists and List detail screens, emoji catalog with family categories, restock picker and \`restockDueItems\` function, real-time sync, offline persistence, bought section, undo, clear bought | Add on one phone appears on the other in < 2 s; airplane-mode test passes |
| 3. Notifications | FCM token registration, permission prompt, `onItemWritten` function, deep link to list, settings toggles, actionable notifications (Mark bought / Undo / Add item), then home-screen widget with tap-to-tick and the Notification Service Extension that keeps it fresh | 20/20 add/buy events notify the other phone, never yourself |
| 4. Polish + compliance | Delete account, privacy policy link, accessibility pass, app icon, empty states, haptics | App Store checklist (section 6) all ticked |
| 5. Release | Archive, upload, TestFlight, then App Store submission | Both phones run the TestFlight build; app approved |

### Useful prompts per phase

- "Implement Phase N from PRD.md. Write security-rules tests first, run them against the emulator, then build the UI."
- "Run `xcodebuild` for the simulator and fix all errors and warnings before telling me you're done."
- "Review the diff for this phase against the acceptance criteria in section 3 and list anything missing."

### Release steps (YOU, with Claude Code guiding)

1. In App Store Connect create the app record (name, bundle ID, SKU).
2. In Xcode: Product → Archive → Distribute App → App Store Connect → Upload.
3. **TestFlight (fastest):** add your partner as a user in App Store Connect (Users and Access) and to the Internal Testing group. They install the TestFlight app and get the build — no Apple review needed. Builds expire after 90 days, so re-upload to keep using it.
4. **App Store (permanent):** fill in the listing, privacy label, screenshots and review notes, then Submit for Review (typically 1–3 days). If you don't want strangers finding it, you can request **unlisted** distribution, which makes it reachable only by direct link.
5. After approval, both of you install from the App Store; updates go through the same Archive → upload → submit loop.
