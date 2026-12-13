import SwiftUI
import SwiftData

private enum PathSession: Identifiable {
    case bot(BotDefinition)
    case puzzles(nodeId: String, title: String, themes: [String], count: Int)
    case drill(DrillDefinition, nodeId: String)
    
    var id: String {
        switch self {
        case .bot(let bot): return "bot-\(bot.id)"
        case .puzzles(let nodeId, _, _, _): return "puzzles-\(nodeId)"
        case .drill(_, let nodeId): return "drill-\(nodeId)"
        }
    }
}

struct PathMapView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [PlayerProfile]
    
    @State private var store = PathProgressStore()
    @State private var selectedNode: PathNode?
    @State private var activeSession: PathSession?
    
    private var profile: PlayerProfile? { profiles.first }
    
    var body: some View {
        NavigationStack {
            ZStack {
                KPColor.Background.soft.ignoresSafeArea()
                AssetPlaceholder("bg-chess-pattern", systemIcon: "square.grid.3x3", size: 280)
                    .opacity(0.1)
                    .allowsHitTesting(false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                
                ScrollView {
                    VStack(spacing: KPSpacing.xxxl) {
                        pathyCoachBanner
                        
                        ForEach(Array(store.chapters.enumerated()), id: \.offset) { chapterIndex, chapter in
                            VStack(spacing: KPSpacing.xl) {
                                chapterHeader(chapterIndex + 1)
                                
                                ForEach(chapter) { node in
                                    nodeView(node)
                                        .onTapGesture {
                                            switch node.state {
                                            case .available, .completed, .inProgress:
                                                selectedNode = node
                                            case .locked:
                                                break
                                            }
                                        }
                                        .accessibilityElement(children: .combine)
                                        .accessibilityLabel("\(node.title), \(accessibilityState(node.state))")
                                        .accessibilityAddTraits(node.state.isInteractable ? .isButton : [])
                                }
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 80)
                }
            }
            .background(KPColor.Background.soft)
            .navigationTitle("Your Path")
            .sheet(item: $selectedNode) { node in
                nodeDetailSheet(node)
            }
            .fullScreenCover(item: $activeSession) { session in
                sessionView(session)
            }
            .onAppear {
                store.applyProgress()
            }
        }
    }
    
    private var pathyCoachBanner: some View {
        HStack(spacing: KPSpacing.md) {
            AssetPlaceholder("pathy-point", systemIcon: "figure.wave", size: 56)
            Text("Pathy: beat the glowing node to keep climbing.")
                .font(KPFont.bodySmall())
                .foregroundColor(KPColor.Text.primary)
            Spacer(minLength: 0)
        }
        .padding(KPSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: KPRadius.lg)
                .fill(KPColor.Background.base)
        )
    }
    
    private func chapterHeader(_ chapter: Int) -> some View {
        HStack {
            Text("Chapter \(chapter)")
                .font(KPFont.displayMedium())
                .foregroundColor(KPColor.Brand.primary)
            Spacer()
        }
    }
    
    private func nodeView(_ node: PathNode) -> some View {
        HStack(spacing: KPSpacing.md) {
            nodeIcon(node)
            
            VStack(alignment: .leading, spacing: KPSpacing.xxs) {
                Text(node.title)
                    .font(KPFont.bodyLarge())
                    .fontWeight(.semibold)
                    .foregroundColor(nodeTextColor(node.state))
                
                nodeStateLabel(node.state)
            }
            
            Spacer()
            
            if case .completed(let stars) = node.state {
                HStack(spacing: 2) {
                    ForEach(0..<stars, id: \.self) { _ in
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundColor(KPColor.Accent.gold)
                    }
                }
            } else if case .locked = node.state {
                Image(systemName: "lock.fill")
                    .foregroundColor(KPColor.Text.secondary)
            }
        }
        .padding(KPSpacing.md)
        .frame(minHeight: 44)
        .background(
            RoundedRectangle(cornerRadius: KPRadius.lg)
                .fill(nodeFillColor(node.state))
                .overlay(
                    RoundedRectangle(cornerRadius: KPRadius.lg)
                        .stroke(nodeBorderColor(node.state), lineWidth: 2)
                )
        )
        .opacity(nodeOpacity(node.state))
    }
    
    private func nodeIcon(_ node: PathNode) -> some View {
        ZStack {
            Circle()
                .fill(nodeIconBackground(node.state))
                .frame(width: 44, height: 44)
            
            switch node.type {
            case .bot(let botId):
                AssetPlaceholder("bot-\(botId)-neutral", systemIcon: "person.circle", size: 36)
            case .puzzle:
                AssetPlaceholder("icon-puzzles", systemIcon: "puzzlepiece.fill", size: 28)
            case .drill:
                AssetPlaceholder("node-drill", systemIcon: "stopwatch.fill", size: 28)
            case .trophy:
                AssetPlaceholder("node-trophy", systemIcon: "trophy.fill", size: 28)
            }
        }
    }
    
    private func nodeStateLabel(_ state: NodeState) -> some View {
        let (text, color): (String, Color) = {
            switch state {
            case .locked: return ("Locked", KPColor.Text.secondary)
            case .available: return ("Available", KPColor.Brand.primary)
            case .inProgress: return ("In Progress", KPColor.Accent.gold)
            case .completed: return ("Completed", KPColor.success)
            }
        }()
        
        return Text(text)
            .font(KPFont.captionLarge())
            .foregroundColor(color)
    }
    
    private func nodeDetailSheet(_ node: PathNode) -> some View {
        VStack(spacing: KPSpacing.xl) {
            Text(node.title)
                .font(KPFont.displayLarge())
                .foregroundColor(KPColor.Text.primary)
            
            switch node.type {
            case .bot(let botId):
                if let bot = BotRoster.bot(withId: botId) {
                    botDetailView(bot)
                }
            case .puzzle(let theme, let count):
                Text("\(count) \(theme) puzzles")
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
            case .drill(let id):
                Text("Complete the \(id) drill")
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
            case .trophy:
                Text("Chapter trophy — finish every node in this chapter")
                    .font(KPFont.body())
                    .foregroundColor(KPColor.Text.secondary)
                    .multilineTextAlignment(.center)
            }
            
            if case .locked = node.state {
                Text("Beat the previous node to unlock")
                    .font(KPFont.captionLarge())
                    .foregroundColor(KPColor.Text.secondary)
            } else {
                KPButton(challengeTitle(for: node), style: .primary) {
                    startNode(node)
                }
            }
            
            KPButton("Back", style: .secondary) {
                selectedNode = nil
            }
        }
        .padding(KPSpacing.xl)
        .presentationDetents([.medium, .large])
    }
    
    private func challengeTitle(for node: PathNode) -> String {
        switch node.type {
        case .bot: return "Challenge"
        case .puzzle: return "Solve Puzzles"
        case .drill: return "Start Drill"
        case .trophy: return "Claim Trophy"
        }
    }
    
    private func startNode(_ node: PathNode) {
        selectedNode = nil
        switch node.type {
        case .bot(let botId):
            if let bot = BotRoster.bot(withId: botId) {
                activeSession = .bot(bot)
            }
        case .puzzle(let theme, let count):
            activeSession = .puzzles(
                nodeId: node.id,
                title: node.title,
                themes: PathPuzzleThemes.themes(for: theme),
                count: count
            )
        case .drill(let id):
            if let drill = DrillCatalog.drill(id: id) {
                activeSession = .drill(drill, nodeId: node.id)
            }
        case .trophy(let chapter):
            activeSession = .puzzles(
                nodeId: node.id,
                title: "Chapter \(chapter) Trophy",
                themes: PathPuzzleThemes.chapterGauntletThemes(chapter: chapter),
                count: 3
            )
        }
    }
    
    @ViewBuilder
    private func sessionView(_ session: PathSession) -> some View {
        switch session {
        case .bot(let bot):
            NavigationStack {
                BotGameView(bot: bot)
            }
        case .puzzles(let nodeId, let title, let themes, let count):
            PathPuzzleSessionView(
                nodeId: nodeId,
                title: title,
                themes: themes,
                count: count
            ) { stars in
                completePathNode(id: nodeId, stars: stars, isTrophy: nodeId.contains("trophy"))
                activeSession = nil
            }
        case .drill(let drill, let nodeId):
            DrillGameView(drill: drill) { stars in
                completePathNode(id: nodeId, stars: max(stars, stars > 0 ? stars : 0), isTrophy: false)
                activeSession = nil
            }
        }
    }
    
    private func completePathNode(id: String, stars: Int, isTrophy: Bool) {
        guard stars > 0 else { return }
        if isTrophy, let profile {
            let chapter: Int = {
                if id.hasPrefix("c3") { return 3 }
                if id.hasPrefix("c2") { return 2 }
                return 1
            }()
            let rewards = RewardCalculator.calculateRewards(
                gameType: .trophy,
                result: .checkmate(winner: .white),
                accuracy: 1.0,
                hintsUsed: 0,
                playerColor: .white
            )
            profile.addXP(rewards.xp)
            profile.addCoins(rewards.coins)
            let badge = Badge(id: "ch\(chapter)", name: "Chapter \(chapter) Complete")
            if !profile.badges.contains(where: { $0.id == badge.id }) {
                profile.badges.append(badge)
            }
            try? modelContext.save()
        }
        store.completeNode(id: id, stars: stars, profile: profile, context: modelContext)
    }
    
    private func botDetailView(_ bot: BotDefinition) -> some View {
        VStack(spacing: KPSpacing.md) {
            AssetPlaceholder("bot-\(bot.id)-neutral", systemIcon: "person.circle", size: 100)
            
            Text(bot.persona)
                .font(KPFont.body())
                .foregroundColor(KPColor.Text.secondary)
                .multilineTextAlignment(.center)
            
            HStack {
                Text("Difficulty:")
                    .font(KPFont.bodySmall())
                    .foregroundColor(KPColor.Text.secondary)
                
                HStack(spacing: KPSpacing.xxs) {
                    ForEach(0..<bot.difficultyTier, id: \.self) { _ in
                        Circle()
                            .fill(KPColor.Brand.primary)
                            .frame(width: 8, height: 8)
                    }
                }
            }
            
            Text("Weakness: \(bot.weaknessHint)")
                .font(KPFont.captionLarge())
                .foregroundColor(KPColor.Text.secondary)
                .padding(KPSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: KPRadius.sm)
                        .fill(KPColor.Background.soft)
                )
        }
    }
    
    private func accessibilityState(_ state: NodeState) -> String {
        switch state {
        case .locked: return "locked"
        case .available: return "available"
        case .inProgress: return "in progress"
        case .completed(let stars): return "completed with \(stars) stars"
        }
    }
    
    private func nodeFillColor(_ state: NodeState) -> Color {
        switch state {
        case .locked: return KPColor.Card.border.opacity(0.2)
        case .available, .inProgress: return KPColor.Background.base
        case .completed: return KPColor.success.opacity(0.1)
        }
    }
    
    private func nodeBorderColor(_ state: NodeState) -> Color {
        switch state {
        case .locked: return KPColor.Card.border
        case .available: return KPColor.Brand.primary
        case .inProgress: return KPColor.Accent.gold
        case .completed: return KPColor.success
        }
    }
    
    private func nodeTextColor(_ state: NodeState) -> Color {
        switch state {
        case .locked: return KPColor.Text.secondary
        default: return KPColor.Text.primary
        }
    }
    
    private func nodeIconBackground(_ state: NodeState) -> Color {
        switch state {
        case .locked: return KPColor.Card.border.opacity(0.3)
        case .available: return KPColor.Brand.primary.opacity(0.2)
        case .inProgress: return KPColor.Accent.gold.opacity(0.2)
        case .completed: return KPColor.success.opacity(0.2)
        }
    }
    
    private func nodeIconColor(_ state: NodeState) -> Color {
        switch state {
        case .locked: return KPColor.Text.secondary
        case .available: return KPColor.Brand.primary
        case .inProgress: return KPColor.Accent.gold
        case .completed: return KPColor.success
        }
    }
    
    private func nodeOpacity(_ state: NodeState) -> Double {
        switch state {
        case .locked: return 0.6
        default: return 1.0
        }
    }
}

private extension NodeState {
    var isInteractable: Bool {
        switch self {
        case .locked: return false
        default: return true
        }
    }
}

extension BotDefinition: Hashable {
    static func == (lhs: BotDefinition, rhs: BotDefinition) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

#Preview {
    PathMapView()
        .modelContainer(for: PlayerProfile.self, inMemory: true)
}
