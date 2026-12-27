import SwiftUI

/// Privacy policy and help, shown inside the app (TestFlight-only v1 needs no public web page).
/// The same text is kept in site/ for publishing if the app ever goes to the App Store.
/// Running your own copy? Check this still describes what you do, especially where data is stored.
struct InfoPage: View {
    struct Section: Identifiable {
        let title: LocalizedStringKey
        let body: LocalizedStringKey
        var id: String { "\(title)" }
    }

    let title: LocalizedStringKey
    let intro: LocalizedStringKey
    let sections: [Section]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Text(intro)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(Theme.Spacing.l)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(Theme.card))
                ForEach(sections) { section in
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text(section.title)
                            .font(Theme.titleFont(.title3))
                            .foregroundStyle(Theme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(section.body)
                            .font(.body)
                            .foregroundStyle(Theme.textPrimary.opacity(0.8))
                    }
                }
            }
            .padding(Theme.Spacing.l)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    static let privacy = InfoPage(
        title: "Privacy",
        intro: "**In short:** Basket stores only what it needs to share your lists with the other person in your household. No ads, no analytics, no tracking, and nothing is sold or shared.",
        sections: [
            .init(title: "What Basket stores",
                  body: "• Your name as you typed it, so your partner sees “Sam bought Milk”.\n• A user ID from Sign in with Apple. Basket never uses your email address.\n• Your household and lists: names, items, quantities, notes, who added or bought something and when, and restock reminders.\n• A notification token for each of your devices."),
            .init(title: "Where it is stored",
                  body: "With Google Firebase in the European Union (Belgium). Notifications are delivered through Apple Push Notification service."),
            .init(title: "Who can see it",
                  body: "Only the people in your household (at most two). Security rules on the server stop anyone else from reading your lists."),
            .init(title: "What Basket does not do",
                  body: "No advertising, analytics or tracking tools. No access to your contacts, photos or location. Your data is never sold or shared."),
            .init(title: "Deleting your data",
                  body: "Settings → Delete account asks you to confirm with Apple, then removes your name, sign-in and device tokens straight away and disconnects Sign in with Apple. If you were the last person in the household, the household and all its lists are deleted too; otherwise your partner keeps the shared lists."),
        ])

    static let help = InfoPage(
        title: "Help",
        intro: "Basket keeps one shared shopping list for the two of you, live on both phones.",
        sections: [
            .init(title: "Inviting your partner",
                  body: "One of you creates the household and shares the 6-character code from the invite card. The other taps **Join with a code**. Codes work once, for 24 hours."),
            .init(title: "Adding and ticking",
                  body: "Type in the bar at the bottom, or tap the grid to add from emoji tiles. Tap a circle to mark something bought; **Undo** and **Bring back in…** appear for a few seconds."),
            .init(title: "Notifications not arriving?",
                  body: "Tap **Send test notification** in Settings. If nothing arrives, check iPhone Settings → Notifications → Basket. You’re never notified about your own changes, and a list can be muted from its ··· menu."),
            .init(title: "Home-screen widget",
                  body: "Long-press the home screen → Edit → Add Widget → Basket. Long-press the widget → Edit Widget to choose which list it shows."),
        ])
}
