---
name: testflight-release
description: Archive Basket and ship it to TestFlight internal testing (Phase 5). Use when preparing a TestFlight build or when Richard asks to get a new version onto both phones.
---

# TestFlight release

v1 is TestFlight internal testing only (docs/08-risks-decisions.md). App Store submission is deferred.

## Before archiving
- Phase review passed; `MARKETING_VERSION` bumped if user-visible change; `CURRENT_PROJECT_VERSION`
  always bumped (in `project.yml`).
- Release config uses the real `GoogleService-Info.plist` and production Firebase (no emulator flags).
- `PrivacyInfo.xcprivacy` present; export compliance: `ITSAppUsesNonExemptEncryption = NO`.

## Archive + upload (Claude runs)
```bash
xcodebuild -project Basket.xcodeproj -scheme Basket -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Basket.xcarchive \
  -allowProvisioningUpdates archive 2>&1 | grep -E 'error:|ARCHIVE'
xcodebuild -exportArchive -archivePath build/Basket.xcarchive -exportPath build/export \
  -exportOptionsPlist scripts/ExportOptions.plist -allowProvisioningUpdates 2>&1 | grep -E 'error:|EXPORT'
```
`ExportOptions.plist`: method `app-store-connect`, destination `upload`, teamID set.
Uploading needs Richard signed into Xcode with his Apple ID (Xcode → Settings → Accounts).

## Richard's steps (give numbered clicks)
1. First time only: App Store Connect → Apps → + → New App (name, bundle ID, SKU `basket`).
2. After upload: TestFlight tab → wait for "Ready to Test" (5–30 min).
3. Users and Access → add partner → Internal Testing group → add both.
4. Partner installs TestFlight from the App Store and accepts the invite.
- Builds expire after 90 days; put a calendar reminder at day 80.
