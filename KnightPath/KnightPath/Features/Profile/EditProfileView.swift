import SwiftUI

/// A picture and a name for the player. Nothing changes until they save.
struct EditProfileView: View {
    @State private var avatar: PlayerAvatar
    @State private var name: String
    @FocusState private var isTyping: Bool
    @Environment(PlayerStore.self) private var player
    @Environment(\.dismiss) private var dismiss

    init(progress: PlayerProgress) {
        _avatar = State(initialValue: progress.avatar)
        _name = State(initialValue: progress.playerName)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Edit Profile").kpText(.title).accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(alignment: .trailing) { KPIconButton(systemName: "xmark", label: "Close without saving") { dismiss() } }
                .padding(KPSpacing.md)
            ScrollViewReader { page in
                ScrollView { choices }
                    .scrollIndicators(.hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: isTyping) { _, typing in
                        guard typing else { return }
                        Task {
                            // Once the keyboard is up, a short phone has little room left.
                            try? await Task.sleep(for: .milliseconds(350))
                            withAnimation { page.scrollTo(Self.nameField, anchor: .bottom) }
                        }
                    }
            }
            Button("Save") {
                player.update { $0.rename(to: name, avatar: avatar) }
                dismiss()
            }
            .buttonStyle(.kpPrimary)
            .padding(KPSpacing.md)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(KPColor.Background.soft)
    }

    private static let nameField = "name"

    private var choices: some View {
        VStack(spacing: KPSpacing.md) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: KPSpacing.sm), count: 4), spacing: KPSpacing.sm) {
                ForEach(PlayerAvatar.allCases) { choice in
                    Button { avatar = choice } label: {
                        AvatarPicture(avatar: choice, size: 68)
                            .padding(5)
                            .overlay { if choice == avatar { Circle().strokeBorder(KPColor.Brand.primary, lineWidth: 3) } }
                            .overlay(alignment: .bottomTrailing) { if choice == avatar { CheckBadge(size: 22) } }
                    }
                    .buttonStyle(KPPressStyle())
                    .accessibilityLabel(choice.title)
                    .accessibilityAddTraits(choice == avatar ? .isSelected : [])
                }
            }
            VStack(alignment: .leading, spacing: KPSpacing.xs) {
                Text("Name").kpText(.label, KPColor.Brand.dark).accessibilityHidden(true)
                TextField("Pick any name", text: $name)
                    .kpText(.heading)
                    .focused($isTyping)
                    .submitLabel(.done)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.words)
                    .onChange(of: name) { _, new in if new.count > PlayerName.limit { name = String(new.prefix(PlayerName.limit)) } }
                    .padding(.horizontal, KPSpacing.md)
                    .frame(minHeight: 52)
                    .kpCard(border: isTyping ? KPColor.Brand.primary : KPColor.Card.border, lineWidth: isTyping ? 2 : 1)
                    .accessibilityLabel("Name")
                Text("A nickname is fine. It stays on this phone, and you can change it any time.")
                    .kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .id(Self.nameField)
        }
        .padding(.horizontal, KPSpacing.md)
        .padding(.bottom, KPSpacing.xs)
    }
}
