import SwiftUI

/// Every finished game, newest first. Pick one to see it again.
struct GameHistoryView: View {
    @State private var filter = Filter.all
    @State private var opened: GameSummary?
    @State private var question: Question?
    @Environment(GameHistory.self) private var history
    @Environment(\.dismiss) private var dismiss

    private enum Filter: String, CaseIterable {
        case all, won, lost

        func shows(_ game: GameSummary) -> Bool {
            switch self {
            case .all: return true
            case .won: return game.outcome == .won
            case .lost: return game.outcome == .lost
            }
        }
    }

    private enum Question: Identifiable {
        case one(GameSummary), all
        var id: String {
            if case .one(let game) = self { return game.id.uuidString }
            return "all"
        }
    }

    private struct Day: Identifiable {
        let id: Date
        var games: [GameSummary]
    }

    var body: some View {
        ZStack {
            KPBackdrop()
            VStack(spacing: KPSpacing.sm) {
                PageTitle(title: "Game History") { dismiss() }.padding(.horizontal, KPSpacing.md)
                if history.games.isEmpty {
                    empty("Play a game and it will be kept here.")
                } else {
                    KPSegments(options: Filter.allCases.map { ($0, $0.rawValue.capitalized) }, selection: $filter).padding(.horizontal, KPSpacing.md)
                    if days.isEmpty { empty(filter == .won ? "No wins yet. The first one is close!" : "No losses here. Keep it up!") } else { list }
                }
            }
            .padding(.top, KPSpacing.xs)
        }
        .fullScreenCover(item: $opened) { SavedGameView(game: $0) }
        .kpDialog(item: $question, dialog)
        #if DEBUG
        .onAppear { if DemoScreen.requested == .savedgame { opened = history.games.first } }
        #endif
    }

    /// Games by the day they ended on.
    private var days: [Day] {
        history.games.filter(filter.shows).reduce(into: []) { days, game in
            let day = Calendar.current.startOfDay(for: game.playedAt)
            if days.last?.id == day { days[days.count - 1].games.append(game) } else { days.append(Day(id: day, games: [game])) }
        }
    }

    private var list: some View {
        List {
            ForEach(days) { day in
                Section {
                    ForEach(day.games) { game in
                        Button { opened = game } label: { GameRow(game: game) }
                            .buttonStyle(KPPressStyle())
                            .swipeActions {
                                Button("Delete") { question = .one(game) }.tint(KPColor.dangerText)
                            }
                    }
                } header: {
                    Text(name(of: day.id)).kpText(.label, KPColor.Brand.dark).textCase(nil).accessibilityAddTraits(.isHeader)
                }
                .plainRow()
            }
            VStack(spacing: 0) {
                Text("Your last \(GameHistory.limit) games are kept, on this phone only.").kpText(.caption, KPColor.Text.secondary)
                    .multilineTextAlignment(.center)
                KPQuietButton(title: "Delete all games") { question = .all }.buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            .plainRow()
        }
        .listStyle(.plain)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
    }

    private func empty(_ text: String) -> some View {
        VStack(spacing: KPSpacing.md) {
            Spacer()
            AssetPlaceholder("pathy-wave", systemIcon: "figure.wave", height: 170)
            Text(text).kpText(.body, KPColor.Text.secondary).multilineTextAlignment(.center)
            Spacer()
            Spacer()
        }
        .padding(.horizontal, KPSpacing.lg)
    }

    private func name(of day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return "Today" }
        if Calendar.current.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(date: .abbreviated, time: .omitted)
    }

    private func dialog(_ question: Question) -> KPDialog {
        switch question {
        case .one(let game): .deleteGame(game) { withAnimation { history.delete(game.id) } }
        case .all:
            KPDialog(art: .picture("pathy-think"), title: "Delete all \(history.games.count) games?",
                     message: "They can't be brought back. Your stars, coins and badges stay.", choices: [
                .init("Keep them", look: .primary),
                .init("Delete all", look: .danger) { withAnimation { history.deleteAll() } }
            ])
        }
    }
}

extension KPDialog {
    static func deleteGame(_ game: GameSummary, action: @escaping () -> Void) -> KPDialog {
        KPDialog(art: .picture("pathy-think"), title: "Delete this game?",
                 message: "\(game.title) goes from your history for good. What you earned stays.", choices: [
            .init("Keep it", look: .primary),
            .init("Delete", look: .danger, action: action)
        ])
    }
}

private extension View {
    func plainRow() -> some View {
        listRowBackground(Color.clear).listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: KPSpacing.md, bottom: 4, trailing: KPSpacing.md))
    }
}

/// Who it was against, how it went and what it was worth.
private struct GameRow: View {
    let game: GameSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: KPSpacing.sm) {
            if !typeSize.isAccessibilitySize { GamePortrait(game: game, size: 56) }
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title).kpText(.body).fontWeight(.bold).lineLimit(typeSize.isAccessibilitySize ? 2 : 1).minimumScaleFactor(0.8)
                Text(game.endingText).kpText(.label, game.outcome.ink)
                Text(facts).kpText(.caption, KPColor.Text.secondary).lineLimit(typeSize.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.75)
                if typeSize.isAccessibilitySize, let stars = game.stars { StarRow(stars: stars, size: 18) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if !typeSize.isAccessibilitySize, let stars = game.stars { StarRow(stars: stars, size: 16) }
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(KPColor.Brand.primary)
        }
        .padding(10)
        .kpCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([game.title, game.endingText, facts, game.stars.map { "\($0) of 3 stars" }].compactMap { $0 }.joined(separator: ", "))
    }

    private var facts: String {
        [game.modeName, "\(game.moveCount) \(game.moveCount == 1 ? "move" : "moves")", game.accuracy.map { "\(Int(($0 * 100).rounded()))% accuracy" }]
            .compactMap { $0 }.joined(separator: " · ")
    }
}

/// The rival's face, or the two-player picture.
struct GamePortrait: View {
    let game: GameSummary
    let size: CGFloat

    var body: some View {
        if let bot = game.bot {
            BotPortrait(bot: bot, size: size)
        } else {
            AssetPlaceholder(game.mode == .passAndPlay ? "icon-passplay" : "bot-\(game.rivalArt)-neutral", systemIcon: "person.fill", size: size)
        }
    }
}

extension GameSummary.Outcome {
    var ink: Color {
        switch self {
        case .won: return KPColor.successText
        case .lost: return KPColor.dangerText
        case .drawn: return KPColor.Accent.goldText
        case .decided: return KPColor.Brand.dark
        }
    }
}
