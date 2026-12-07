import SwiftUI

struct InviteLibraryView: View {
    let store: DemoStore
    let onCreate: () -> Void
    let onOpenPassport: (PopinEvent) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showDemo = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Invites")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(PopinTheme.paper)
                        .accessibilityAddTraits(.isHeader)
                    if store.draftEvent == nil {
                        Text("Sample events")
                            .font(.subheadline)
                            .foregroundStyle(PopinTheme.secondary)
                    }
                }
                if let event = store.draftEvent {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 14) {
                            Image(systemName: "square.and.pencil")
                                .font(.title3)
                                .foregroundStyle(PopinTheme.paper)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(event.title)
                                    .font(.headline)
                                    .foregroundStyle(PopinTheme.paper)
                                Text("Your draft · Not published")
                                    .font(.caption)
                                    .foregroundStyle(PopinTheme.secondary)
                            }
                            Spacer()
                            Button(action: onCreate) {
                                Text("Edit")
                                    .font(.subheadline)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("Edit invite draft")
                        }
                        NavigationLink(value: event.id) {
                            Label("Preview as attendee", systemImage: "person.crop.rectangle")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.borderless)
                    .tint(PopinTheme.lilac)
                    .padding(18)
                    .background(PopinTheme.surface, in: RoundedRectangle(cornerRadius: 18))
                }
                if store.draftEvent != nil {
                    Text("Sample events")
                        .font(.headline)
                        .foregroundStyle(PopinTheme.secondary)
                        .accessibilityAddTraits(.isHeader)
                }
                LazyVGrid(columns: dynamicTypeSize.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 240), spacing: 24, alignment: .top)], alignment: .leading, spacing: 32) {
                    ForEach(store.events) { event in
                        NavigationLink(value: event.id) {
                            inviteCard(event)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(inviteLabel(event))
                        .accessibilityHint("Opens the event invite")
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 1200)
            .frame(maxWidth: .infinity)
        }
        .background(PopinTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar, .tabBar)
        .toolbar(.hidden, for: .bottomBar)
        .toolbar {
            if #available(iOS 26.0, *) {
                ToolbarItem(placement: .topBarLeading) { PopinWordmark() }
                    .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .topBarLeading) { PopinWordmark() }
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Create event", systemImage: "plus", action: onCreate)
                    .labelStyle(.iconOnly)
                    .tint(.white)
                Menu {
                    Button("About this demo", systemImage: "info.circle") { showDemo = true }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("Invite options")
                .tint(.white)
            }
        }
        .navigationDestination(for: String.self) { eventID in
            if let event = store.event(withID: eventID) {
                EventView(store: store, event: event, showsBackButton: true, onCreate: onCreate) {
                    onOpenPassport(event)
                }
            }
        }
        .sheet(isPresented: $showDemo) { DemoDetailsView(store: store) }
    }

    private func inviteCard(_ event: PopinEvent) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            InviteArtwork(design: event.design, game: event.game)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(event.title.replacingOccurrences(of: "\n", with: " "))
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(PopinTheme.paper)
                    .fixedSize(horizontal: false, vertical: true)
                Text(event.dateLabel)
                    .font(.subheadline)
                    .foregroundStyle(PopinTheme.paper.opacity(0.8))
                Text(event.location)
                    .font(.caption)
                    .foregroundStyle(PopinTheme.secondary)
                if store.stamp(for: event) != nil {
                    Label("Stamp collected", systemImage: "checkmark.seal")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(PopinTheme.lilac)
                        .padding(.top, 4)
                } else if store.rsvp(for: event) != nil {
                    Label("You’re going", systemImage: "checkmark.circle")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(PopinTheme.lilac)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
    }

    private func inviteLabel(_ event: PopinEvent) -> String {
        var details = [event.title.replacingOccurrences(of: "\n", with: " "), event.dateLabel, event.location]
        if store.stamp(for: event) != nil {
            details.append("Stamp collected")
        } else if store.rsvp(for: event) != nil {
            details.append("RSVP confirmed")
        }
        return details.joined(separator: ", ")
    }
}
