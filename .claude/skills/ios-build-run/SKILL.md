---
name: ios-build-run
description: Build Basket for the simulator or Richard's iPhone and launch it. Use after any Swift/project.yml change, or when asked to run, show or screenshot the app.
---

# Build and run Basket

Output must show **errors and warnings only** — never paste full xcodebuild logs into context.

## Simulator (default)
1. `scripts/build.sh` — regenerates the project from `project.yml`, builds, prints only our
   errors/warnings plus `BUILD OK` / `BUILD FAILED`. For heavy builds, delegate to the
   `build-runner` subagent instead.
2. If it fails, use the `fix-build-errors` skill.
3. To launch: prefer XcodeBuildMCP tools (`build_run_sim`) if connected; otherwise:
   ```bash
   APP=$(find build/DerivedData/Build/Products/Debug-iphonesimulator -maxdepth 1 -name 'Basket.app')
   xcrun simctl boot "iPhone 17" 2>/dev/null; open -a Simulator
   xcrun simctl install booted "$APP" && xcrun simctl launch booted <bundle ID from Config/>
   ```
4. Verify visually with a screenshot (`xcrun simctl io booted screenshot build/shot.png`) and
   look at it before claiming a UI change works.

## Richard's iPhone
- Needs: iPhone plugged in (or same Wi-Fi after first pairing), Developer Mode on, team set in
  `Config/Local.xcconfig` (`DEVELOPMENT_TEAM`). Find the device: `xcrun devicectl list devices`.
- Build: `xcodebuild -project Basket.xcodeproj -scheme Basket -destination 'id=<UDID>' -derivedDataPath build/DerivedData -allowProvisioningUpdates build 2>&1 | grep -E 'error:|BUILD'`
- Install + launch: `xcrun devicectl device install app --device <UDID> <path to Debug-iphoneos/Basket.app>`
  then `xcrun devicectl device process launch --device <UDID> <bundle ID from Config/>`.
- First run on a free/personal team: Richard must trust the developer in
  Settings → General → VPN & Device Management. Give him numbered steps (house rule 3).
