import SwiftUI

private enum ComposerStep: String, CaseIterable, Identifiable {
    case details = "Details", design = "Design"
    var id: String { rawValue }
}

/// A guided invitation designer. The composition is always handled by Popin.
struct InviteComposer: View {
    let store: DemoStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var draft: InviteDraft
    @State private var step: ComposerStep = .details
    @State private var showDiscard = false
    private let original: InviteDraft

    init(store: DemoStore) {
        self.store = store
        let initial = store.inviteDraft ?? InviteDraft()
        original = initial
        _draft = State(initialValue: initial)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let wide = geometry.size.width >= 600 && !dynamicTypeSize.isAccessibilitySize
                VStack(spacing: 0) {
                    Picker("Invite setup", selection: $step) {
                        ForEach(ComposerStep.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    if wide && step == .design {
                        HStack(alignment: .top, spacing: 0) {
                            ScrollView { preview.padding(24) }
                                .frame(width: geometry.size.width * 0.46)
                            editor(showPreview: false)
                        }
                    } else {
                        editor(showPreview: step == .design)
                    }
                }
            }
            .background(PopinTheme.background)
            .navigationTitle(store.inviteDraft == nil ? "Create invite" : "Edit invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        if draft != original { showDiscard = true } else { dismiss() }
                    }
                    .labelStyle(.iconOnly)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 9) {
                    if step == .details {
                        Button("Continue to design") { step = .design }
                            .buttonStyle(PopinButtonStyle())
                    } else {
                        Button("Save draft") {
                            store.saveInviteDraft(draft)
                            dismiss()
                        }
                        .buttonStyle(PopinButtonStyle())
                        .disabled(!draft.isValid)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .background(PopinTheme.background)
            }
            .confirmationDialog("Discard your unsaved changes?", isPresented: $showDiscard, titleVisibility: .visible) {
                Button("Discard changes", role: .destructive) { dismiss() }
            }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(draft != original)
        .tint(PopinTheme.accent)
    }

    private func editor(showPreview: Bool) -> some View {
        Form {
            if showPreview {
                Section {
                    compactPreview
                        .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                        .listRowBackground(Color.clear)
                }
            }
            if step == .details { detailFields }
            else { designFields }
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .id(step)
    }

    private var detailFields: some View {
        Group {
            Section("Event details") {
                labeledField("Event name") {
                    TextField("Event name", text: limited($draft.title, to: 80), prompt: Text("Friday watch party"))
                }
                labeledField("Host") {
                    TextField("Host", text: limited($draft.host, to: 50), prompt: Text("Club or organizer"))
                }
                labeledField("Game or category") {
                    TextField("Game or category", text: limited($draft.game, to: 24))
                }
                DatePicker("When", selection: $draft.startsAt, displayedComponents: [.date, .hourAndMinute])
                labeledField("Meeting place") {
                    TextField("Meeting place", text: limited($draft.location, to: 80), prompt: Text("Venue or online location"))
                }
            }
            Section {
                TextField("Guest note", text: limited($draft.note, to: 280), prompt: Text("Anything guests should know?"), axis: .vertical)
                    .lineLimit(3...5)
            } header: { Text("Guest note (optional)") }
            Section {
                labeledField("Community name") {
                    TextField("Community name", text: communityField(\.communityName, limit: 60), prompt: Text("Campus Gaming Discord"))
                }
                labeledField("Invite link") {
                    TextField("Invite link", text: communityField(\.communityLink, limit: 2048), prompt: Text("https://…"))
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } header: {
                Text("Community (optional)")
            } footer: {
                if draft.hasCommunityDetails && draft.community == nil {
                    Text("Enter a community name and a valid link starting with https://.")
                } else {
                    Text("Guests can open this link from the invite and their passport stamp.")
                }
            }
        }
    }

    private func labeledField<Field: View>(_ title: String, @ViewBuilder field: () -> Field) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(PopinTheme.secondary)
                .accessibilityHidden(true)
            field().accessibilityLabel(title)
        }
        .padding(.vertical, 4)
    }

    private var designFields: some View {
        Group {
            if !draft.isValid {
                Section {
                    Button("Review event details") { step = .details }
                } footer: {
                    if draft.hasCommunityDetails && draft.community == nil {
                        Text("Complete the community name and HTTPS link, or clear both fields.")
                    } else {
                        Text("Add an event name, host, game or category, and meeting place before saving.")
                    }
                }
            }
            Section("Pick a composition") {
                ForEach(InviteLayout.allCases) { layout in
                    choice(layout.rawValue, subtitle: layoutDescription(layout), selected: draft.design.layout == layout) { draft.design.layout = layout }
                }
            }
            Section("Set the mood") {
                Picker("Headline", selection: $draft.design.mood) {
                    ForEach(InviteMood.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
            }
            Section {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    ForEach(InvitePalette.allCases) { palette in
                        Button { draft.design.palette = palette } label: {
                            VStack(spacing: 8) {
                                Circle().fill(palette.color)
                                    .frame(width: 40, height: 40)
                                    .overlay {
                                        if draft.design.palette == palette {
                                            Image(systemName: "checkmark").font(.headline).foregroundStyle(PopinTheme.background)
                                        }
                                    }
                                Text(palette.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(PopinTheme.paper)
                            }
                            .frame(maxWidth: .infinity, minHeight: 80)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(palette.rawValue)
                        .accessibilityAddTraits(draft.design.palette == palette ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            } header: { Text("Choose a color") }
        }
    }

    private var compactPreview: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            InviteArtwork(design: draft.design, game: draft.game.isEmpty ? "YOUR EVENT" : draft.game)
                .frame(width: 128)
            VStack(alignment: .leading, spacing: 6) {
                Text("Invite preview")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PopinTheme.secondary)
                    .accessibilityAddTraits(.isHeader)
                Text(draft.title.isEmpty ? "Your event" : draft.title)
                    .font(.headline)
                    .foregroundStyle(PopinTheme.paper)
                Text(draft.startsAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(PopinTheme.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Invite preview")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PopinTheme.secondary)
                .accessibilityAddTraits(.isHeader)
            InviteArtwork(design: draft.design, game: draft.game.isEmpty ? "YOUR EVENT" : draft.game)
            Text(draft.title.isEmpty ? "Your next watch party" : draft.title)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(PopinTheme.paper)
            VStack(alignment: .leading, spacing: 6) {
                Text(draft.startsAt.formatted(date: .abbreviated, time: .shortened))
                Text(draft.location.isEmpty ? "Somewhere good" : draft.location)
                Text("Hosted by \(draft.host.isEmpty ? "you" : draft.host)")
            }
            .font(.caption)
            .foregroundStyle(PopinTheme.secondary)
            if !draft.note.isEmpty {
                Text(draft.note).font(.subheadline).foregroundStyle(PopinTheme.paper)
            }
            if let community = draft.community {
                Label(community.name, systemImage: "person.2")
                    .font(.subheadline)
                    .foregroundStyle(PopinTheme.lilac)
            }
        }
        .frame(maxWidth: 440)
        .frame(maxWidth: .infinity)
    }

    private func choice(_ title: String, subtitle: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(PopinTheme.paper)
                    Text(subtitle).font(.caption).foregroundStyle(PopinTheme.secondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? PopinTheme.lilac : PopinTheme.secondary)
            }
            .padding(.vertical, 6)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func layoutDescription(_ layout: InviteLayout) -> String {
        switch layout {
        case .bold: "Oversized, left-aligned headline"
        case .social: "Centered headline and pin"
        case .ticket: "Border and ticket stub"
        }
    }

    private func limited(_ binding: Binding<String>, to limit: Int) -> Binding<String> {
        Binding(get: { binding.wrappedValue }, set: { binding.wrappedValue = String($0.prefix(limit)) })
    }

    private func communityField(_ field: WritableKeyPath<InviteDraft, String?>, limit: Int) -> Binding<String> {
        Binding(
            get: { draft[keyPath: field] ?? "" },
            set: { value in draft[keyPath: field] = value.isEmpty ? nil : String(value.prefix(limit)) }
        )
    }
}
