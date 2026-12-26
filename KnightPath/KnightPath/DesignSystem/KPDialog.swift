import SwiftUI

/// The app's own pop-up card, used wherever a question or a short menu needs the whole screen's attention.
struct KPDialog {
    enum Art {
        case picture(String)
        case rival(BotDefinition)
        case symbol(String)
    }

    struct Choice {
        let title: String
        var look: KPButtonStyle.Look = .secondary
        var isEnabled = true
        /// Runs once the card is gone. Nothing to run means the button only closes it.
        var action: (() -> Void)?

        init(_ title: String, look: KPButtonStyle.Look = .secondary, isEnabled: Bool = true, action: (() -> Void)? = nil) {
            self.title = title
            self.look = look
            self.isEnabled = isEnabled
            self.action = action
        }
    }

    var art: Art?
    let title: String
    var message: String?
    let choices: [Choice]
}

/// For a dialog that is simply there or not.
struct KPQuestion: Identifiable { let id = 0 }

extension View {
    func kpDialog(isPresented: Binding<Bool>, _ dialog: @escaping () -> KPDialog) -> some View {
        kpDialog(item: Binding { isPresented.wrappedValue ? KPQuestion() : nil } set: { isPresented.wrappedValue = $0 != nil }) { _ in
            dialog()
        }
    }

    func kpDialog<Item: Identifiable>(item: Binding<Item?>, _ dialog: @escaping (Item) -> KPDialog) -> some View {
        modifier(KPDialogHost(item: item, dialog: dialog))
    }
}

/// Shows the card in a clear cover, so it sits over the tab bar too, however small the view that asks.
private struct KPDialogHost<Item: Identifiable>: ViewModifier {
    @Binding var item: Item?
    let dialog: (Item) -> KPDialog
    @State private var shown: Item?
    @State private var isOpen = false
    @State private var chosen: (() -> Void)?

    func body(content: Content) -> some View {
        content
            .onChange(of: item?.id, initial: true) { if item == nil { close() } else { open() } }
            .fullScreenCover(item: $shown, onDismiss: finish) { shown in
                KPDialogView(dialog: dialog(shown), isOpen: isOpen) { choice in
                    guard isOpen else { return }
                    chosen = choice?.action
                    close()
                }
                .presentationBackground(.clear)
                .onAppear { withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) { isOpen = true } }
            }
    }

    private func open() {
        guard shown == nil, let item else { return }
        chosen = nil
        quietly { shown = item }
    }

    /// The card leaves first, then the cover goes without its usual slide.
    private func close() {
        guard shown != nil else { return }
        withAnimation(.easeOut(duration: 0.16)) { isOpen = false } completion: {
            quietly {
                shown = nil
                item = nil
            }
        }
    }

    private func finish() {
        isOpen = false
        let action = chosen
        chosen = nil
        action?()
    }

    private func quietly(_ change: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction, change)
    }
}

private struct KPDialogView: View {
    let dialog: KPDialog
    let isOpen: Bool
    let onChoice: (KPDialog.Choice?) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack {
            Color(hex: 0x1B1440).opacity(0.55).ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { onChoice(nil) }
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }.scrollIndicators(.hidden)
            }
            .frame(maxWidth: 330)
            .padding(.horizontal, KPSpacing.lg)
            .padding(.vertical, KPSpacing.sm)
            .scaleEffect(isOpen || reduceMotion ? 1 : 0.88)
        }
        .opacity(isOpen ? 1 : 0)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onChoice(nil) }
    }

    private var card: some View {
        VStack(spacing: KPSpacing.sm) {
            if let art = dialog.art, !typeSize.isAccessibilitySize { picture(art).accessibilityHidden(true) }
            Text(dialog.title).kpText(.title).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let message = dialog.message {
                Text(message).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 10) {
                ForEach(dialog.choices, id: \.title) { choice in
                    Button(choice.title) { onChoice(choice) }
                        .buttonStyle(KPButtonStyle(look: choice.look, height: 50, lines: typeSize.isAccessibilitySize ? 2 : 1))
                        .disabled(!choice.isEnabled)
                }
            }
            .padding(.top, KPSpacing.xxs)
        }
        .padding(KPSpacing.lg)
        .kpCard(KPColor.softFill, radius: KPRadius.sheet)
    }

    @ViewBuilder
    private func picture(_ art: KPDialog.Art) -> some View {
        switch art {
        case .picture(let name): AssetPlaceholder(name, systemIcon: "figure.wave", height: 104)
        case .rival(let bot): BotPortrait(bot: bot, size: 84, isRound: true)
        case .symbol(let name):
            Image(systemName: name).font(.system(size: 34, weight: .bold)).foregroundStyle(.white)
                .frame(width: 72, height: 80).background(HexagonShape().fill(KPColor.primaryFill))
        }
    }
}

extension View {
    /// For cards drawn over a screen: VoiceOver stays inside, starts at the top, and its escape gesture leaves.
    func kpModal(onEscape: @escaping () -> Void) -> some View {
        accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, onEscape)
            .onAppear { AccessibilityNotification.ScreenChanged().post() }
    }
}
