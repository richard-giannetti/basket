# Set up your own copy

This takes you from a clone to the app on two iPhones. First get it running in the simulator with
the [README](../README.md), which needs no accounts.

Never commit `GoogleService-Info.plist` or a `.p8` key. Git ignores both in this project.

## 1. Join the Apple Developer Program

Enrol at [developer.apple.com/programs](https://developer.apple.com/programs/). Approval can take a
day or two. Your **Team ID** is on the Membership details page: 10 letters and numbers.

In Xcode, open Settings → Accounts and sign in with the same Apple Account.

## 2. Create the Firebase project

1. In the [Firebase console](https://console.firebase.google.com), create a project. You don't need Analytics.
2. Upgrade it to the **Blaze** plan, which Cloud Functions require. Set a budget alert.
3. Create a **Firestore** database in production mode, in location **europe-west1**. You can't move
   it later. For another location, see [Changing the region](#changing-the-region) first.
4. Add an **iOS app** with a bundle ID of your own, such as `com.yourname.basket`.
5. Download `GoogleService-Info.plist` and put it in `Basket/Resources/`.
6. In **Authentication → Sign-in method**, enable **Apple**. Step 5 fills in the rest.

## 3. Save your settings

```bash
scripts/setup.sh
```

It asks for the app name, bundle ID, Team ID and Firebase project ID, and saves them in
`Config/Local.xcconfig`. The bundle ID must match the one you gave Firebase.

## 4. Deploy the server and run on your iPhone

```bash
firebase login
scripts/deploy.sh
```

The first deploy can fail while Google sets up permissions. Wait a few minutes and run it again.

Then plug in your iPhone, run `open Basket.xcodeproj`, choose your phone and press Run. Xcode
registers the bundle ID, extensions and App Group with Apple for you.

If Firebase settings exist, the app uses your real project. To go back to the local test server, add
`-useEmulator` under Product → Scheme → Edit Scheme → Run → Arguments.

## 5. Connect notifications and account deletion

Both need keys from [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources).
Apple lets you download each `.p8` file **once**, so keep it somewhere safe.

**Notifications**

1. Keys → **+** → tick **Apple Push Notifications service (APNs)** → for the environment choose
   Sandbox & Production → register and download.
2. Firebase → Project settings → Cloud Messaging → your iOS app → upload the key with its Key ID and
   your Team ID. If it shows separate development and production slots, fill in both.
3. In the app: Settings → **Send test notification**.

**Account deletion**

Apple requires apps to disconnect Sign in with Apple when someone deletes their account.

1. Identifiers → **+** → **Services IDs** → name it, for example `com.yourname.basket.signin`.
2. Open it, tick **Sign in with Apple** → Configure. Choose your app as the primary App ID, and enter:
   - Domain: `YOUR_PROJECT_ID.firebaseapp.com`
   - Return URL: `https://YOUR_PROJECT_ID.firebaseapp.com/__/auth/handler`
3. Keys → **+** → tick **Sign in with Apple** → Configure → choose your app → register and download.
4. Firebase → Authentication → Sign-in method → Apple. Enter the Services ID, then under **OAuth code
   flow configuration** your Team ID, the Key ID and the contents of the `.p8` file.

Without this, deleting an account shows "Couldn't disconnect from Apple" and offers to delete anyway.

## 6. Send it to both phones with TestFlight

1. In [App Store Connect](https://appstoreconnect.apple.com), Apps → **+** → New App. Pick your
   bundle ID and any free name.
2. Run `scripts/release.sh`. It raises the build number, builds and uploads.
3. In Users and Access, invite your partner. They accept by email.
4. In your app's TestFlight tab, create an internal testing group and add both of you.
5. When the build says Ready to Test, both install Apple's TestFlight app and open the invite.

**Builds stop working after 90 days.** Set a reminder to run `scripts/release.sh` again before then.

TestFlight suits a household. Apple may reject near-identical copies of an app, so expect to change
yours a good deal before submitting it to the public App Store. You'd also need a hosted privacy
policy; [site/](../site) has a starting point.

## Changing the region

Do this before the first deploy, and use the same region everywhere:

- the Firestore location in the Firebase console
- `functions/src/index.ts` and `Basket/App/AppConfig.swift`
- the tests and `scripts/fake-partner.sh`: find them with `git grep europe-west1`
- the "Where it is stored" text in `Basket/Features/Settings/InfoPages.swift`

## If something goes wrong

| Problem | Try |
| --- | --- |
| `emulators.sh` complains about Java | `brew install openjdk@25` |
| "Config/Local.xcconfig is missing" | Run `scripts/setup.sh` |
| Sign in with Apple fails | Check that the bundle ID matches in Firebase and `Config/Local.xcconfig` |
| No notifications | Check the APNs key in Firebase, then use Send test notification in the app |
| Xcode can't find a new file | Run `xcodegen generate` |
