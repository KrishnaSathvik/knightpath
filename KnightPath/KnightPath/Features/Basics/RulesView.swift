import SwiftUI

/// Every rule in one place, each with a board to try it on.
struct RulesView: View {
    @State private var topic: RuleTopic?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Text(topic?.title ?? "Rules of Chess").kpText(.title).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 52)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay(alignment: .leading) {
                    if topic != nil { KPIconButton(systemName: "chevron.left", label: "All rules") { withAnimation(.easeInOut(duration: 0.2)) { topic = nil } } }
                }
                .overlay(alignment: .trailing) { KPIconButton(systemName: "xmark", label: "Close") { dismiss() } }
                .padding(.horizontal, KPSpacing.md)
                .padding(.vertical, KPSpacing.sm)
            if let topic { TopicPage(topic: topic).id(topic.id) } else { list }
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(KPColor.Background.soft)
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: KPSpacing.xs) {
                PiecesTable()
                ForEach(RulesLibrary.topics) { rule in
                    Button { withAnimation(.easeInOut(duration: 0.2)) { topic = rule } } label: {
                        HStack(spacing: KPSpacing.sm) {
                            LessonIcon(name: rule.icon)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(rule.title).kpText(.body).fontWeight(.bold)
                                Text(rule.summary).kpText(.caption, KPColor.Text.secondary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
                        }
                        .padding(.horizontal, KPSpacing.sm)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .kpCard()
                    }
                    .buttonStyle(KPPressStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                }
            }
            .padding(.horizontal, KPSpacing.md)
            .padding(.bottom, KPSpacing.lg)
        }
        .scrollIndicators(.hidden)
    }
}

/// How each piece moves, in one line.
private struct PiecesTable: View {
    private let moves = [
        ("pawn", "One square ahead, or two on its first move. Takes diagonally."),
        ("knight", "In an L, two and one. Jumps over anything."),
        ("bishop", "Any distance, diagonally."),
        ("rook", "Any distance, straight."),
        ("queen", "Any distance, straight or diagonally."),
        ("king", "One square, any direction, never into check.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("How the pieces move").kpText(.label, KPColor.Brand.dark).accessibilityAddTraits(.isHeader)
            ForEach(moves, id: \.0) { piece, words in
                HStack(spacing: KPSpacing.sm) {
                    LessonIcon(name: piece)
                    Text(words).kpText(.caption).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(piece.capitalized): \(words)")
            }
        }
        .padding(KPSpacing.sm)
        .kpCard()
    }
}

private struct TopicPage: View {
    let topic: RuleTopic
    @State private var session: BasicsSession?

    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.sm) {
                if let session {
                    PathySays(session: session, isShort: true)
                    ExerciseBoard(session: session)
                    HStack(spacing: KPSpacing.sm) {
                        if session.status == .done {
                            Button("Try it again") { session.restartStep() }.buttonStyle(.kpSecondary)
                            if !session.isLastStep { Button("Next example") { session.next() }.buttonStyle(KPButtonStyle(height: 46)) }
                        } else {
                            Button("Show me") { Task { await session.showMe() } }.buttonStyle(.kpSecondary).disabled(!session.canShowMe)
                        }
                    }
                    .padding(.horizontal, KPSpacing.md)
                }
                VStack(alignment: .leading, spacing: KPSpacing.xs) {
                    ForEach(topic.points, id: \.self) { point in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Circle().fill(KPColor.Brand.primary).frame(width: 6, height: 6).offset(y: -2)
                            Text(point).kpText(.body).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(KPSpacing.md)
                .kpCard()
                .padding(.horizontal, KPSpacing.md)
            }
            .padding(.bottom, KPSpacing.lg)
        }
        .scrollIndicators(.hidden)
        .onAppear { if session == nil { session = topic.lesson.map { BasicsSession(lesson: $0) } } }
        .onDisappear { session?.stop() }
    }
}
