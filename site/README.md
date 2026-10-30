# Web pages (not published)

Privacy policy and help pages for a future App Store release. v1 is TestFlight-only, so the
same text is shown inside the app (Settings → Privacy / Help) and nothing is on the web.

To publish later: replace `CONTACT_EMAIL` in both pages (ask Richard which address), add
`"hosting": {"public": "site"}` to firebase.json, then
`firebase deploy --only hosting --project basket-app-57a1b`. Ask Richard before publishing.
