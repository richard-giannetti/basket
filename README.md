# Basket

A shared shopping list for two people, as a native iPhone app you run yourself.

When one of you adds or buys something, the other's phone says so: "Sam bought Milk".

- Live lists on both phones, including edits made with no signal
- Notifications for adds and buys, grouped so they don't pile up
- Home Screen and Lock Screen widgets; tick items off from the Home Screen
- Emoji tiles for quick adding, and reminders to restock things you buy often
- Sign in with Apple. No ads, no analytics

There is no public download. You build your own copy, with your own database, so your lists stay
with you.

## Why I made this

Our shopping lists lived in chat messages, notes and our heads. Things got bought twice, or not at
all, because each of us assumed the other had done it.

I wanted one live list on both phones, and a message the moment something was bought, by name. There
are good shared list apps already, but I wanted one with no ads or subscription that we fully control.

I built it with [Claude Code](https://claude.com/claude-code). The spec, plan and working notes are all in
this repository, if you're curious how that went.

It works for us, so I'm sharing it for anyone who'd like the same for their home.

## What you need

| | Try it in the simulator | Use it on your iPhones |
| --- | --- | --- |
| Mac with a current Xcode | Yes | Yes |
| Apple Developer Program (99 USD a year) | No | Yes |
| Firebase project on the pay-as-you-go plan | No | Yes, with a payment card |
| iPhones on iOS 18 or later | No | Yes |

Two people should stay within Firebase's free allowance, but set a budget alert.

## Try it in the simulator

You need [Homebrew](https://brew.sh) and Node 22.

```bash
brew install xcodegen openjdk@25
npm install -g firebase-tools
git clone https://github.com/richard-giannetti/basket.git
cd basket
(cd functions && npm ci)
scripts/emulators.sh
```

`emulators.sh` is a local test server, so leave it running. In a second Terminal window:

```bash
cd basket
xcodegen generate
open Basket.xcodeproj
```

Choose an iPhone simulator, press Run, then tap **Continue as test user**. To see the shared side,
create a household and add a pretend partner with the code it shows:
`scripts/fake-partner.sh ABC234 Sam`

## Put it on your iPhones

Follow [docs/SETUP.md](docs/SETUP.md). It covers Firebase, notifications and TestFlight.

## How it works

SwiftUI app and widgets → Firestore for live sync → Cloud Functions (TypeScript) for invites,
notifications and restock reminders. The [architecture page](docs/05-architecture.md) has the data
model and security rules, and [PRD.md](PRD.md) is the index to the full spec.

## Limits

- Exactly two people per household
- iPhone only, English only
- Data is stored in Belgium (`europe-west1`) unless you change the region
- Not on the App Store

## Contributing

This is a personal project, and I reply when I have time. See [CONTRIBUTING.md](CONTRIBUTING.md).
Report security problems privately, as described in [SECURITY.md](SECURITY.md).

## Licence

[MIT](LICENSE). Copy it, change it, make it yours.
