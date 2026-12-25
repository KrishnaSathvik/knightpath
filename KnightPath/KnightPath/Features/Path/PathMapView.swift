import SwiftUI

struct PathMapView: View {
    @Environment(PlayerStore.self) private var player

    var body: some View {
        let states = player.nodeStates
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: KPSpacing.md) {
                    KPHeader()
                    ForEach(PathData.chapters) { chapter in
                        ChapterMap(chapter: chapter, states: states, currentID: player.currentNode?.id).id(chapter.id)
                    }
                }
                .padding(.top, 2)
                .padding(.bottom, KPSpacing.md)
            }
            .scrollIndicators(.hidden)
            .onAppear {
                guard let id = player.currentNode.flatMap({ PathData.chapter(ofNode: $0.id)?.id }), id > 1 else { return }
                scroll.scrollTo(id, anchor: .top)
            }
        }
    }
}

/// One chapter: its ribbon, the winding trail, every stop and the trophy at the end.
private struct ChapterMap: View {
    let chapter: Chapter
    let states: [String: NodeState]
    let currentID: String?
    @Environment(AppRouter.self) private var router
    @State private var nudged: String?
    @State private var nudges: CGFloat = 0

    /// Stop centers: across as a fraction, down in points. The trophy always takes the last place.
    private static let spots: [(x: CGFloat, y: CGFloat)] = [(0.25, 54), (0.64, 60), (0.79, 190), (0.42, 268), (0.2, 400), (0.62, 478)]
    /// Where the hero stands while pointing at each stop, and which way they face.
    private static let heroSpots: [(x: CGFloat, y: CGFloat, faces: CGFloat)] = [
        (0.46, 168, 1), (0.38, 158, -1), (0.47, 160, -1), (0.74, 320, 1), (0.5, 380, 1), (0.88, 520, 1)
    ]
    private static let trophyY: CGFloat = 636
    private static let height: CGFloat = 730

    private var stops: [PathNode] { chapter.nodes.filter { $0.type != .trophy } }

    var body: some View {
        VStack(spacing: KPSpacing.sm) {
            RibbonBanner(title: "Chapter \(chapter.id): \(chapter.name)")
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .topLeading) {
                    scenery(width)
                    trail(width)
                    ForEach(Array(stops.enumerated()), id: \.element.id) { index, node in
                        PathStop(node: node, state: states[node.id] ?? .locked) { press(node) }
                            .modifier(ShakeEffect(count: nudged == node.id ? nudges : 0))
                            .position(x: Self.spots[index].x * width, y: Self.spots[index].y + 12)
                    }
                    if let index = stops.firstIndex(where: { $0.id == currentID }) { hero(index, width) }
                    if let trophy = chapter.nodes.last {
                        ChapterTrophy(chapter: chapter.id, state: states[trophy.id] ?? .locked) { press(trophy) }
                            .modifier(ShakeEffect(count: nudged == trophy.id ? nudges : 0))
                            .position(x: width / 2, y: Self.trophyY)
                    }
                }
            }
            .frame(height: Self.height)
        }
    }

    private func press(_ node: PathNode) {
        if states[node.id]?.isOpen == true {
            router.open(node)
        } else {
            nudged = node.id
            HapticsService.shared.rigid()
            withAnimation(.linear(duration: 0.35)) { nudges += 1 }
        }
    }

    private func hero(_ index: Int, _ width: CGFloat) -> some View {
        let spot = Self.heroSpots[index]
        return HeroPointer()
            .scaleEffect(x: spot.faces)
            .position(x: spot.x * width, y: spot.y)
            .allowsHitTesting(false)
    }

    private func trail(_ width: CGFloat) -> some View {
        var points = stops.indices.map { CGPoint(x: Self.spots[$0].x * width, y: Self.spots[$0].y) }
        points.append(CGPoint(x: width / 2, y: Self.trophyY - 30))
        let reached = stops.lastIndex { states[$0.id]?.isOpen == true } ?? (states[chapter.nodes[0].id]?.isOpen == true ? 0 : -1)
        let isDone = chapter.nodes.last.flatMap { states[$0.id]?.isOpen } ?? false
        return ZStack {
            TrailShape(points: points)
                .stroke(KPColor.Brand.mist.opacity(0.8), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [8, 11]))
            if reached >= 0 {
                TrailShape(points: Array(points.prefix(isDone ? points.count : reached + 1)))
                    .stroke(KPColor.Brand.light, style: StrokeStyle(lineWidth: 5.5, lineCap: .round, dash: [8, 11]))
            }
        }
        .accessibilityHidden(true)
    }

    private func scenery(_ width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            castle(82).position(x: width * 0.9, y: 66)
            castle(60).position(x: width * 0.1, y: 190)
            castle(74).position(x: width * 0.1, y: 545)
            castle(66).position(x: width * 0.92, y: 372)
            ghost("queen", 92).position(x: width * 0.07, y: 78)
            ghost("king", 100).position(x: width * 0.94, y: 262)
            ghost("pawn", 92).position(x: width * 0.08, y: 300)
            ghost("rook", 80).position(x: width * 0.9, y: 650)
            ghost("knight", 74).position(x: width * 0.09, y: 672)
            cloud.position(x: width * 0.44, y: 8)
            cloud.position(x: width * 0.6, y: 146)
            cloud.position(x: width * 0.86, y: 470)
            cloud.position(x: width * 0.33, y: 560)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func castle(_ size: CGFloat) -> some View {
        AssetPlaceholder("scene-castle", systemIcon: "building.columns", size: size).saturation(0.6).opacity(0.24)
    }

    private func ghost(_ kind: String, _ size: CGFloat) -> some View {
        AssetPlaceholder("piece-w-\(kind)", systemIcon: "crown", size: size).colorMultiply(KPColor.Brand.mist).opacity(0.26)
    }

    private var cloud: some View {
        Image(systemName: "cloud.fill").font(.system(size: 34)).foregroundStyle(KPColor.Background.lavender.opacity(0.8))
    }
}

/// Smooth line through the stops.
private struct TrailShape: Shape {
    let points: [CGPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        for index in points.indices.dropLast() {
            let a = points[max(0, index - 1)], b = points[index], c = points[index + 1], d = points[min(points.count - 1, index + 2)]
            path.addCurve(to: c, control1: CGPoint(x: b.x + (c.x - a.x) / 5, y: b.y + (c.y - a.y) / 5),
                          control2: CGPoint(x: c.x - (d.x - b.x) / 5, y: c.y - (d.y - b.y) / 5))
        }
        return path
    }
}

private struct HeroPointer: View {
    @State private var isUp = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        AssetPlaceholder("hero-point", systemIcon: "figure.wave", height: 104)
            .background(alignment: .bottom) { Ellipse().fill(KPColor.Brand.deep.opacity(0.12)).frame(width: 70, height: 12).offset(y: 5) }
            .offset(y: isUp ? -4 : 2)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { isUp = true }
            }
    }
}

/// A stop on the trail: opponent, puzzle set or drill.
private struct PathStop: View {
    let node: PathNode
    let state: NodeState
    let action: () -> Void

    private var isLocked: Bool { !state.isOpen }
    private var isCurrent: Bool { state == .current }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                marker
                    .overlay(alignment: .bottomTrailing) { badge.offset(x: 3, y: 2) }
                    .background { if isCurrent { CurrentGlow(size: 104) } }
                if isLocked {
                    Text("???").kpText(.label, KPColor.Text.secondary)
                } else {
                    StarRow(stars: state.stars, size: 17, isArched: true)
                }
            }
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLocked ? "Locked stop" : node.title)
        .accessibilityValue(isLocked ? "" : isCurrent ? "Up next" : "\(state.stars) of 3 stars")
        .accessibilityHint(isLocked ? "Finish the stop before it to open this one" : "")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var marker: some View {
        switch node.type {
        case .bot(let id):
            if let bot = BotRoster.bot(withId: id) {
                BotPortrait(bot: bot, size: isCurrent ? 82 : 64, isRound: true)
                    .overlay { if isCurrent { Circle().strokeBorder(KPColor.Brand.primary, lineWidth: 3) } }
                    .saturation(isLocked ? 0 : 1)
                    .opacity(isLocked ? 0.65 : 1)
            }
        case .puzzles, .trophy:
            tile(RoundedRectangle(cornerRadius: 14, style: .continuous)) {
                PuzzleShape().fill(.white).frame(width: 30, height: 30)
            }
        case .drill:
            tile(HexagonShape()) { Image(systemName: "stopwatch").font(.system(size: 28, weight: .bold)).foregroundStyle(.white) }
        }
    }

    private func tile(_ shape: some InsettableShape, @ViewBuilder icon: () -> some View) -> some View {
        shape.fill(.white)
            .overlay { shape.strokeBorder(KPColor.Card.border, lineWidth: 1) }
            .overlay {
                shape.inset(by: 5)
                    .fill(isLocked ? LinearGradient(colors: [KPColor.Brand.mist, Color(hex: 0xA9A0CC)], startPoint: .top, endPoint: .bottom)
                          : KPColor.primaryFill)
            }
            .overlay { icon() }
            .frame(width: 62, height: 64)
            .shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 4, y: 3)
    }

    @ViewBuilder
    private var badge: some View {
        switch state {
        case .locked: LockBadge(size: 24).overlay { Circle().strokeBorder(.white, lineWidth: 2) }
        case .done: CheckBadge(size: 24, color: KPColor.Brand.primary).overlay { Circle().strokeBorder(.white, lineWidth: 2) }
        case .current: EmptyView()
        }
    }
}

/// Soft purple light that breathes around the stop you're on.
private struct CurrentGlow: View {
    let size: CGFloat
    @State private var isWide = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [KPColor.Brand.light.opacity(0.75), KPColor.Brand.light.opacity(0)], center: .center,
                                 startRadius: size * 0.3, endRadius: size * 0.62))
            .frame(width: size * 1.25, height: size * 1.25)
            .scaleEffect(isWide ? 1.1 : 0.95)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { isWide = true }
            }
    }
}

private struct ChapterTrophy: View {
    let chapter: Int
    let state: NodeState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                podium
                VStack(spacing: -10) {
                    AssetPlaceholder("icon-trophy-shield", systemIcon: "trophy.fill", height: 92)
                        .saturation(state.isOpen ? 1 : 0.15)
                        .opacity(state.isOpen ? 1 : 0.75)
                    Color.clear.frame(height: 62)
                }
                Text(label)
                    .kpText(.caption, .white)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(KPColor.primaryFill))
                    .padding(.bottom, 8)
            }
            .overlay { if state.isOpen { SparkleField(spots: [(0.16, 0.12, 14), (0.84, 0.1, 13), (0.24, 0.42, 9), (0.78, 0.44, 15)]) } }
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.isOpen ? "Chapter \(chapter) trophy" : "Chapter \(chapter) trophy, locked")
        .accessibilityAddTraits(.isButton)
    }

    private var label: String {
        switch state {
        case .done: return "Chapter \(chapter)\nComplete!"
        case .current: return "Win the\ntrophy"
        case .locked: return "Chapter \(chapter)\nTrophy"
        }
    }

    private var podium: some View {
        ZStack(alignment: .bottom) {
            step(width: 184, height: 42, top: Color(hex: 0xF1EFF6), side: Color(hex: 0xD6D1E4))
            step(width: 130, height: 34, top: KPColor.Accent.goldLight, side: KPColor.Accent.gold).padding(.bottom, 22)
            step(width: 96, height: 26, top: Color(hex: 0xFFE68A), side: Color(hex: 0xE8960F)).padding(.bottom, 40)
        }
        .saturation(state.isOpen ? 1 : 0.3)
    }

    /// A short cylinder.
    private func step(width: CGFloat, height: CGFloat, top: Color, side: Color) -> some View {
        let lid = width * 0.2
        return ZStack(alignment: .top) {
            VStack(spacing: -lid / 2) {
                Rectangle().fill(side).frame(width: width, height: height - lid / 2).padding(.top, lid / 2)
                Ellipse().fill(side).frame(width: width, height: lid)
            }
            Ellipse().fill(top).frame(width: width, height: lid)
        }
    }
}
