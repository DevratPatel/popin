import SwiftUI

private enum EventSheet: String, Identifiable {
    case rsvp, stamp, demo
    var id: String { rawValue }
}

struct EventView: View {
    let store: DemoStore
    var event = PopinEvent.sample
    var showsBackButton = false
    var onCreate: (() -> Void)? = nil
    var isAppClip = false
    var onOpenPassport: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var sheet: EventSheet?
    @State private var openPassportAfterDismiss = false

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize
            let pinsResponse = !wide && !dynamicTypeSize.isAccessibilitySize
            ScrollView {
                VStack(alignment: .leading, spacing: wide ? 36 : 24) {
                    if wide {
                        HStack(alignment: .top, spacing: 32) {
                            InviteArtwork(design: event.design, game: event.game, portrait: true)
                                .frame(width: min(460, (geometry.size.width - 80) * 0.48))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 28) {
                                invitation
                                eventDetails
                                responseBar
                                communitySection
                                aboutEvent
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.bottom, 32)
                    } else {
                        invitation
                        eventDetails
                        if !pinsResponse { responseBar }
                        communitySection
                        InviteArtwork(design: event.design, game: event.game)
                            .accessibilityHidden(true)
                        aboutEvent
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 20)
                .frame(maxWidth: wide ? 1100 : 560)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if pinsResponse { responseBar.padding(.horizontal, 24).padding(.top, 10).background(PopinTheme.background) }
            }
        }
        .background(PopinTheme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(!showsBackButton)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar, .tabBar)
        .toolbar(.hidden, for: .bottomBar)
        .toolbar {
            if isAppClip {
                if #available(iOS 26.0, *) {
                    ToolbarItem(placement: .topBarLeading) { PopinWordmark() }
                        .sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarLeading) { PopinWordmark() }
                }
            }
            ToolbarItemGroup(placement: .primaryAction) {
                if let onCreate {
                    Button("Create event", systemImage: "plus", action: onCreate)
                        .labelStyle(.iconOnly)
                        .tint(.white)
                }
                Menu {
                    if store.rsvp(for: event) != nil && store.stamp(for: event) == nil {
                        Button("Edit RSVP", systemImage: "pencil") { sheet = .rsvp }
                    }
                    Button("About this demo", systemImage: "info.circle") { sheet = .demo }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("Invite options")
                .tint(.white)
            }
        }
        .sheet(item: $sheet, onDismiss: {
            if openPassportAfterDismiss {
                openPassportAfterDismiss = false
                onOpenPassport?()
            }
        }) { destination in
            switch destination {
            case .rsvp: RSVPView(store: store, event: event)
            case .stamp:
                StampSheet(store: store, event: event, isAppClip: isAppClip, canOpenPassport: onOpenPassport != nil) {
                    openPassportAfterDismiss = true
                }
            case .demo: DemoDetailsView(store: store)
            }
        }
    }

    private var aboutEvent: some View {
        Group {
            if !event.description.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("About the event").font(.headline).accessibilityAddTraits(.isHeader)
                    Text(event.description)
                        .font(.subheadline)
                        .foregroundStyle(PopinTheme.secondary)
                        .lineSpacing(4)
                }
                .padding(.top, 4)
            }
        }
    }

    @ViewBuilder
    private var communitySection: some View {
        if let community = event.community {
            CommunityLinkView(community: community)
                .padding(.horizontal, 14)
                .background(PopinTheme.surface, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private var invitation: some View {
        VStack(alignment: .leading, spacing: 10) {
            if event.isLocalDraft {
                Text("Attendee preview")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PopinTheme.secondary)
            }
            Text(event.title.replacingOccurrences(of: "\n", with: " "))
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .tracking(-1)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(PopinTheme.paper)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 9) {
                Image("PopinPin")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 21)
                    .padding(7)
                    .background(PopinTheme.surface, in: Circle())
                    .accessibilityHidden(true)
                Text("Hosted by \(event.host)")
                    .font(.subheadline)
                    .foregroundStyle(PopinTheme.secondary)
            }
        }
    }

    private var eventDetails: some View {
        VStack(alignment: .leading, spacing: 12) {
            detailRow("calendar", label: "When", value: event.dateLabel)
            detailRow("mappin", label: "Where", value: event.location)
        }
        .accessibilityElement(children: .contain)
    }

    private func detailRow(_ symbol: String, label: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(PopinTheme.lilac)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(PopinTheme.paper)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(value)")
    }

    private var responseBar: some View {
        VStack(spacing: 12) {
            if let rsvp = store.rsvp(for: event) {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(spacing: 8))
                layout {
                    Label(store.stamp(for: event) == nil ? "RSVP confirmed" : "Stamp collected", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(PopinTheme.lilac)
                    if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                    Text(rsvp.rawValue).foregroundStyle(PopinTheme.secondary)
                }
                .font(.subheadline.weight(.medium))
            }
            Button {
                if store.rsvp(for: event) == nil { sheet = .rsvp }
                else { sheet = .stamp }
            } label: {
                HStack(spacing: 10) {
                    Text(responseTitle)
                    Image(systemName: responseSymbol)
                        .accessibilityHidden(true)
                }
            }
            .buttonStyle(PopinButtonStyle())
        }
        .padding(.bottom, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(PopinTheme.background)
    }

    private var responseTitle: String {
        if store.stamp(for: event) != nil { return "View stamp" }
        return store.rsvp(for: event) == nil ? "RSVP" : "Try demo check-in"
    }

    private var responseSymbol: String {
        if store.stamp(for: event) != nil { return "sparkles" }
        switch store.rsvp(for: event) {
        case nil: return "arrow.right"
        case .online: return "link"
        case .inPerson: return "qrcode.viewfinder"
        }
    }
}

struct CommunityLinkView: View {
    let community: EventCommunity

    var body: some View {
        Link(destination: community.url) {
            Label("Open \(community.name)", systemImage: "arrow.up.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PopinTheme.lilac)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityHint("Opens the community website or app")
    }
}

private struct RSVPView: View {
    let store: DemoStore
    let event: PopinEvent
    @Environment(\.dismiss) private var dismiss
    @State private var participation: Participation?

    init(store: DemoStore, event: PopinEvent) {
        self.store = store
        self.event = event
        _participation = State(initialValue: store.rsvp(for: event))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("How are you joining?")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .accessibilityAddTraits(.isHeader)
                        Text(event.title.replacingOccurrences(of: "\n", with: " "))
                            .foregroundStyle(PopinTheme.secondary)
                    }
                    VStack(spacing: 12) {
                        option(.inPerson, symbol: "mappin.and.ellipse", detail: event.location)
                        option(.online, symbol: "play.rectangle", detail: "Join from anywhere")
                    }
                    Button(store.rsvp(for: event) == nil ? "Confirm RSVP" : "Save RSVP") {
                        guard let participation else { return }
                        store.reserve(participation, for: event)
                        dismiss()
                    }
                    .buttonStyle(PopinButtonStyle())
                    .disabled(participation == nil)
                    Text("This demo RSVP is saved on this device.")
                        .font(.footnote)
                        .foregroundStyle(PopinTheme.secondary)
                }
                .padding(24)
            }
            .background(PopinTheme.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(PopinTheme.background)
    }

    private func option(_ value: Participation, symbol: String, detail: String) -> some View {
        Button { participation = value } label: {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: symbol)
                    .font(.title3)
                    .frame(width: 28)
                    .foregroundStyle(PopinTheme.lilac)
                VStack(alignment: .leading, spacing: 4) {
                    Text(value.rawValue).font(.headline).foregroundStyle(PopinTheme.paper)
                    Text(detail).font(.caption).foregroundStyle(PopinTheme.secondary)
                }
                Spacer(minLength: 4)
                Image(systemName: participation == value ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(participation == value ? PopinTheme.lilac : PopinTheme.secondary)
            }
            .padding(18)
            .background(PopinTheme.surface, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(participation == value ? PopinTheme.accent : .clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(participation == value ? .isSelected : [])
    }
}

private struct StampSheet: View {
    let store: DemoStore
    let event: PopinEvent
    let isAppClip: Bool
    let canOpenPassport: Bool
    let onOpenPassport: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text(store.stamp(for: event) == nil ? "Demo check-in" : "Stamp collected")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    if let stamp = store.stamp(for: event) {
                        StampView(participation: stamp, game: event.game, eventTitle: event.title.replacingOccurrences(of: "\n", with: " "), style: event.stampStyle)
                        Text(isAppClip ? "Your demo stamp is saved in this App Clip." : "Saved to your passport.")
                            .foregroundStyle(PopinTheme.secondary)
                            .multilineTextAlignment(.center)
                        Button(canOpenPassport ? "Open passport" : "Done") {
                            if canOpenPassport { onOpenPassport() }
                            dismiss()
                        }
                        .buttonStyle(PopinButtonStyle())
                    } else if let participation = store.rsvp(for: event) {
                        let online = participation == .online
                        Image(systemName: online ? "link" : "qrcode.viewfinder")
                            .font(.system(size: 72, weight: .light))
                            .foregroundStyle(PopinTheme.lilac)
                            .padding(24)
                        Text(online ? "Remote guests would check in through an event link." : "Guests at the venue would scan a check-in QR code.")
                            .foregroundStyle(PopinTheme.secondary)
                            .multilineTextAlignment(.center)
                        Button(online ? "Simulate online check-in" : "Simulate in-person check-in") {
                            store.simulateCheckIn(for: event)
                        }
                            .buttonStyle(PopinButtonStyle())
                    }
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
            }
            .background(PopinTheme.background)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly)
                }
            }
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(PopinTheme.background)
    }
}

struct DemoDetailsView: View {
    let store: DemoStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("RSVPs and stamps stay on this device. Check-in is simulated.")
                }
                Section {
                    Button("Reset demo", role: .destructive) { confirmReset = true }
                } footer: {
                    Text("The app and App Clip currently keep separate demo data.")
                }
            }
            .navigationTitle("About this demo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Reset all demo RSVPs and collected stamps?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset demo", role: .destructive) { store.reset(); dismiss() }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview("Invitation") {
    EventView(store: DemoStore(defaults: UserDefaults(suiteName: "preview.invitation")!))
        .preferredColorScheme(.dark)
}
