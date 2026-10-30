import SwiftUI

/// Phase 1 home: who is in the household and the invite card. Lists arrive in Phase 2.
struct HomeView: View {
    @Environment(AppSession.self) private var session
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    if let household = session.household, let uid = session.uid {
                        Card {
                            Text("Your household")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary.opacity(0.6))
                            MemberRow(name: household.name(of: uid) ?? String(localized: "You"),
                                      detail: String(localized: "You"))
                            if let partner = household.partnerId(of: uid) {
                                MemberRow(name: household.name(of: partner) ?? String(localized: "Partner"),
                                          detail: String(localized: "Joined"))
                            } else {
                                MemberRow(name: String(localized: "Your partner"),
                                          detail: String(localized: "Not joined yet"),
                                          waiting: true)
                            }
                        }

                        if !household.isFull {
                            InviteCard()
                        } else {
                            Card {
                                Text("You're all set — nice.")
                                    .font(Theme.titleFont(.title3))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("Shopping lists arrive in the next update.")
                                    .font(.body)
                                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
                            }
                        }
                    }
                }
                .padding(Theme.Spacing.l)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle(session.household?.name ?? AppConfig.displayName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView().tint(Theme.accent) }
        }
    }
}

private struct MemberRow: View {
    let name: String
    let detail: String
    var waiting = false

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Group {
                if waiting {
                    Image(systemName: "person.badge.clock")
                } else {
                    Text(String(name.prefix(1)).uppercased())
                }
            }
            .font(.headline)
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(Circle().fill(waiting ? AnyShapeStyle(.gray.opacity(0.4)) : AnyShapeStyle(.tint)))
            .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(name).font(.body).foregroundStyle(Theme.textPrimary)
                Text(detail).font(.subheadline).foregroundStyle(Theme.textPrimary.opacity(0.6))
            }
        }
        .accessibilityElement(children: .combine)
    }
}
