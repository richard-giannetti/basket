import SwiftUI

/// Lists home (US-4): cards with colour, icon and unbought count; tap to open, swipe to
/// edit/delete, long-press and drag to reorder.
struct ListsView: View {
    @Environment(AppSession.self) private var session
    @Environment(NotificationManager.self) private var notifications
    @State private var store: HouseholdStore
    @State private var showPrimer = false
    @State private var path: [String] = []
    @State private var editing: ListEditorSheet.Mode?
    @State private var deleting: ShoppingList?
    @State private var showSettings = false
    @State private var showInvite = false

    init(householdId: String, uid: String) {
        _store = State(initialValue: HouseholdStore(householdId: householdId, uid: uid))
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let household = session.household, !household.isFull {
                    Button { showInvite = true } label: { InviteBanner() }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(store.lists) { list in
                    ListCard(list: list, count: store.unboughtCounts[list.id])
                        // Hidden link keeps the whole card tappable without a chevron outside it.
                        .background(NavigationLink(value: list.id) { EmptyView() }.opacity(0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .swipeActions(edge: .trailing) {
                        Button("Delete", systemImage: "trash", role: .destructive) { deleting = list }
                        Button("Edit", systemImage: "pencil") { editing = .edit(list) }
                            .tint(.gray)
                    }
                    .contextMenu {
                        Button("Edit list", systemImage: "pencil") { editing = .edit(list) }
                        Button("Delete list", systemImage: "trash", role: .destructive) { deleting = list }
                    }
                }
                .onMove { store.moveLists(from: $0, to: $1) }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .overlay {
                if store.listsLoaded && store.lists.isEmpty {
                    ContentUnavailableView {
                        Label("No lists yet", systemImage: "basket")
                    } description: {
                        Text("Make one for the supermarket, the pharmacy, or IKEA.")
                    } actions: {
                        Button("New list") { editing = .create }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle(session.household?.name ?? AppConfig.displayName)
            .navigationDestination(for: String.self) { listId in
                ListDetailView(listId: listId, store: store)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { editing = .create } label: { Image(systemName: "plus") }
                        .accessibilityLabel("New list")
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let notice = store.notice {
                    NoticeCapsule(text: notice)
                        .task {
                            try? await Task.sleep(for: .seconds(3))
                            store.notice = nil
                        }
                }
            }
        }
        .sheet(item: $editing) { mode in
            ListEditorSheet(mode: mode, store: store).tint(Theme.accent)
        }
        .sheet(isPresented: $showSettings) { SettingsView().tint(Theme.accent) }
        .sheet(isPresented: $showInvite) { InviteSheet().tint(Theme.accent) }
        .sheet(isPresented: $showPrimer) {
            NotificationPrimerSheet(partnerName: partnerName).tint(Theme.accent)
        }
        .confirmationDialog(deleteTitle, isPresented: deletingBinding, titleVisibility: .visible) {
            Button("Delete list and its items", role: .destructive) {
                if let deleting { store.deleteList(deleting.id) }
            }
        } message: {
            Text("This removes it for both of you.")
        }
        .onAppear {
            store.start()
            if let household = session.household { store.ensureCatalog(household: household) }
            openPendingList()
            WidgetSync.flushPendingWrites()
        }
        .task {
            // Ask about notifications only once the household is set up.
            await notifications.refreshStatus()
            if notifications.shouldExplain { showPrimer = true }
        }
        .onChange(of: notifications.pendingListId) { openPendingList() }
        .onDisappear { store.stop() }
        .onChange(of: store.lists) {
            // Partner deleted the list that is open here → go back with a note.
            if let open = path.last, store.list(open) == nil {
                path.removeAll()
                store.notice = String(localized: "That list was deleted.")
            }
        }
    }

    private var partnerName: String? {
        guard let uid = session.uid, let household = session.household,
              let partner = household.partnerId(of: uid) else { return nil }
        return household.name(of: partner)
    }

    /// From a tapped notification or a basket://list/<id> link.
    private func openPendingList() {
        guard let id = notifications.pendingListId else { return }
        notifications.pendingListId = nil
        path = [id]
    }

    private var deleteTitle: String {
        String(localized: "Delete “\(deleting?.name ?? "")”?")
    }

    private var deletingBinding: Binding<Bool> {
        Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
    }
}

private struct ListCard: View {
    let list: ShoppingList
    let count: Int?
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title3) private var iconSize: CGFloat = 48

    var body: some View {
        // Very large text: icon above the name so long names don't break mid-word.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.m))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.l))
        layout {
            Image(systemName: list.iconSymbol)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: iconSize, height: iconSize)
                .background(Circle().fill(Color(hex: list.colorHex)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .font(Theme.titleFont(.title3))
                    .foregroundStyle(Theme.textPrimary)
                Text(countText)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Theme.Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous).fill(Theme.card))
        .accessibilityElement(children: .combine)
    }

    private var countText: String {
        switch count {
        case nil: ""
        case 0: String(localized: "All done")
        case let n?: String(localized: "\(n) to buy")
        }
    }
}

private struct InviteBanner: View {
    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: "person.badge.plus")
                .font(.title3)
                .foregroundStyle(.tint)
            VStack(alignment: .leading) {
                Text("Invite your partner").font(.headline).foregroundStyle(Theme.textPrimary)
                Text("Share a code so you both see the same lists.")
                    .font(.subheadline).foregroundStyle(Theme.textPrimary.opacity(0.6))
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding(Theme.Spacing.l)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .strokeBorder(.tint.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5])))
    }
}

/// Small capsule message at the bottom of a screen.
struct NoticeCapsule: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, Theme.Spacing.m)
            .background(Capsule().fill(Theme.card).shadow(color: .black.opacity(0.12), radius: 8, y: 2))
            .padding(.bottom, Theme.Spacing.s)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct InviteSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView { InviteCard().padding(Theme.Spacing.l) }
                .background(Theme.background.ignoresSafeArea())
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
