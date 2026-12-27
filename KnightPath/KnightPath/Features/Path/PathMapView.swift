import SwiftUI

struct PathMapView: View {
    @Environment(PlayerStore.self) private var player
    /// What opens the locked stop that was just pressed.
    @State private var notice: String?
    @State private var noticeCount = 0

    var body: some View {
        let states = player.nodeStates
        GeometryReader { proxy in
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 10) {
                        KPHeader()
                        ForEach(PathData.chapters) { chapter in
                            ChapterMap(chapter: chapter, states: states, currentID: player.currentNode?.id, onLocked: show).id(chapter.id)
                        }
                    }
                    .padding(.top, 2)
                    .padding(.bottom, KPSpacing.md)
                }
                .scrollIndicators(.hidden)
                .onAppear {
                    guard let id = player.currentNode?.id, !isInView(id, height: proxy.size.height) else { return }
                    scroll.scrollTo(id, anchor: .center)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if let notice { LockedNotice(text: notice).transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: notice)
        .task(id: noticeCount) {
            guard notice != nil, (try? await Task.sleep(for: .seconds(4))) != nil else { return }
            notice = nil
        }
    }

    private func show(_ text: String) {
        notice = text
        noticeCount += 1
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    /// Whether a stop already shows with the map at its top, so the header can stay put.
    private func isInView(_ id: String, height: CGFloat) -> Bool {
        guard let first = PathData.chapters.first else { return true }
        guard let index = first.nodes.firstIndex(where: { $0.id == id }), index < ChapterMap.spots.count else { return false }
        return ChapterMap.spots[index].y + 250 < height
    }
}

/// Says how to open a locked stop, over the bottom of the map for a few seconds.
private struct LockedNotice: View {
    let text: String

    var body: some View {
        HStack(spacing: KPSpacing.sm) {
            LockBadge(size: 28)
            Text(text).kpText(.label).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(KPSpacing.sm)
        .kpCard(KPColor.softFill, border: KPColor.Brand.mist)
        .padding(.horizontal, KPSpacing.md)
        .padding(.bottom, KPSpacing.xs)
        .allowsHitTesting(false)
    }
}

/// One chapter: its ribbon, the winding trail, every stop and the trophy at the end.
private struct ChapterMap: View {
    let chapter: Chapter
    let states: [String: NodeState]
    let currentID: String?
    let onLocked: (String) -> Void
    @Environment(PlayerStore.self) private var player
    @Environment(AppRouter.self) private var router
    @State private var nudged: String?
    @State private var nudges: CGFloat = 0

    /// Stop centers: across as a fraction, down in points. The trophy always takes the last place.
    fileprivate static let spots: [(x: CGFloat, y: CGFloat)] = [(0.25, 38), (0.62, 42), (0.81, 148), (0.47, 172), (0.23, 262), (0.79, 372)]
    /// Where the hero stands while each stop is up, clear of every stop and its name, and which way they face.
    private static let heroSpots: [(x: CGFloat, y: CGFloat, faces: CGFloat)] = [
        (0.17, 178, -1), (0.17, 178, -1), (0.8, 286, 1), (0.72, 284, 1), (0.6, 304, 1), (0.5, 372, -1)
    ]
    private static let trophyY: CGFloat = 512
    private static let height: CGFloat = 596

    private var stops: [PathNode] { chapter.nodes.filter { $0.type != .trophy } }

    var body: some View {
        VStack(spacing: 6) {
            RibbonBanner(title: "Chapter \(chapter.id): \(chapter.name)")
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .topLeading) {
                    scenery(width)
                    trail(width)
                    ForEach(Array(stops.enumerated()), id: \.element.id) { index, node in
                        PathStop(node: node, state: states[node.id] ?? .locked, unlock: PathRules.unlockText(for: node, in: states)) { press(node) }
                            .modifier(ShakeEffect(count: nudged == node.id ? nudges : 0))
                            .position(x: Self.spots[index].x * width, y: Self.spots[index].y + 12)
                    }
                    if let index = stops.firstIndex(where: { $0.id == currentID }) { hero(index, width) }
                    if let currentID { marker(for: currentID) }
                    if let trophy = chapter.nodes.last {
                        ChapterTrophy(chapter: chapter.id, state: states[trophy.id] ?? .locked, unlock: PathRules.unlockText(for: trophy, in: states)) { press(trophy) }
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
            router.open(node, for: player)
        } else {
            nudged = node.id
            HapticsService.shared.rigid()
            withAnimation(.linear(duration: 0.35)) { nudges += 1 }
            if let text = PathRules.unlockText(for: node, in: states) { onLocked(text) }
        }
    }

    /// An invisible line at the current stop's height, for the map to scroll to.
    @ViewBuilder
    private func marker(for id: String) -> some View {
        if chapter.nodes.contains(where: { $0.id == id }) {
            let y = stops.firstIndex { $0.id == id }.map { Self.spots[$0].y } ?? Self.trophyY
            VStack(spacing: 0) {
                Color.clear.frame(width: 1, height: y)
                Color.clear.frame(width: 1, height: 1).id(id)
            }
            .accessibilityHidden(true)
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
        let last = points.count - 1, walked = isDone ? last : max(0, reached)
        let dashes = StrokeStyle(lineWidth: 5.5, lineCap: .round, dash: [7, 11])
        return ZStack {
            TrailShape(points: points, from: walked, to: last).stroke(KPColor.Brand.mist.opacity(0.85), style: dashes)
            TrailShape(points: points, from: 0, to: walked).stroke(KPColor.Brand.light, style: dashes)
        }
        .accessibilityHidden(true)
    }

    private func scenery(_ width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            scene("queen", 92, 0.08, 62, width)
            scene("palace", 66, 0.86, 34, width)
            scene("castle", 74, 0.33, 116, width)
            scene("tower", 66, 0.09, 176, width)
            scene("chapel", 62, 0.93, 238, width)
            scene("bishop", 112, 0.94, 318, width)
            scene("pawn", 104, 0.06, 376, width)
            scene("castle", 86, 0.3, 390, width)
            scene("fort", 78, 0.12, 545, width)
            scene("keep", 84, 0.88, 482, width)
            scene("rook", 58, 0.8, 560, width)
            scene("trees", 44, 0.94, 572, width)
            cloud.position(x: width * 0.44, y: 0)
            cloud.position(x: width * 0.62, y: 120)
            cloud.position(x: width * 0.5, y: 432)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func scene(_ name: String, _ height: CGFloat, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat) -> some View {
        AssetPlaceholder("map-\(name)", systemIcon: "building.columns", height: height).position(x: x * width, y: y)
    }

    private var cloud: some View {
        Image(systemName: "cloud.fill").font(.system(size: 30)).foregroundStyle(KPColor.Background.lavender.opacity(0.7))
    }
}

/// Smooth line through the stops, or the stretch of it between two of them.
private struct TrailShape: Shape {
    let points: [CGPoint]
    let from: Int
    let to: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard points.indices.contains(from), points.indices.contains(to) else { return path }
        path.move(to: points[from])
        for index in from..<to {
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
        AssetPlaceholder("hero-point", systemIcon: "figure.wave", height: 124)
            .background(alignment: .bottom) { Ellipse().fill(KPColor.Brand.deep.opacity(0.12)).frame(width: 82, height: 13).offset(y: 5) }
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
    /// What opens it, while it's locked.
    let unlock: String?
    let action: () -> Void

    private var isLocked: Bool { !state.isOpen }
    private var isCurrent: Bool { state == .current }

    var body: some View {
        Button(action: action) {
            VStack(spacing: isCurrent ? 9 : 2) {
                marker
                    .overlay(alignment: .bottomTrailing) { badge.offset(x: 3, y: 2) }
                    .overlay(alignment: .bottom) { if isCurrent { hereMark.offset(y: 7) } }
                    .background { if isCurrent { CurrentGlow(size: 104) } }
                if !isLocked { StarRow(stars: state.stars, size: 17, isArched: true) }
            }
            .overlay(alignment: .bottom) { name.alignmentGuide(.bottom) { $0[.top] - 1 } }
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLocked ? "\(node.title), locked" : node.title)
        .accessibilityValue(isLocked ? "" : isCurrent ? "Up next" : "\(state.stars) of 3 stars")
        .accessibilityHint(unlock ?? "")
        .accessibilityAddTraits(.isButton)
    }

    /// Hangs below, so it never moves the stop off the trail.
    private var name: some View {
        Text(node.shortTitle)
            .kpText(.tiny, isLocked ? KPColor.Text.secondary : KPColor.Text.primary)
            .fontWeight(.bold)
            .fixedSize()
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(Capsule().fill(.white.opacity(0.88)))
    }

    @ViewBuilder
    private var marker: some View {
        switch node.type {
        case .bot(let id):
            if let bot = BotRoster.bot(withId: id) {
                BotPortrait(bot: bot, size: isCurrent ? 82 : 64, isRound: true)
                    .overlay { if isCurrent { Circle().strokeBorder(KPColor.Brand.light, lineWidth: 3).padding(-3) } }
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

    /// The small arrow under the stop you're on.
    private var hereMark: some View {
        Triangle().fill(.white).frame(width: 9, height: 7).offset(y: 1)
            .frame(width: 22, height: 18)
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(KPColor.Brand.dark)
                    .overlay { RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(.white, lineWidth: 1.5) }
            }
    }

    private func tile(_ shape: some InsettableShape, @ViewBuilder icon: () -> some View) -> some View {
        shape.fill(.white)
            .overlay { shape.strokeBorder(Color(hex: 0xC9C2DE), lineWidth: 1.5) }
            .overlay {
                shape.fill(isLocked ? LinearGradient(colors: [KPColor.Brand.mist, Color(hex: 0xA9A0CC)], startPoint: .top, endPoint: .bottom)
                           : KPColor.primaryFill)
                    .padding(5)
            }
            .overlay { icon() }
            .frame(width: 62, height: 64)
            .shadow(color: KPColor.Brand.deep.opacity(0.18), radius: 4, y: 3)
    }

    @ViewBuilder
    private var badge: some View {
        switch state {
        case .locked: LockBadge(size: 24).overlay { Circle().strokeBorder(.white, lineWidth: 2) }
        // Skipped at the start, so there's nothing to tick off yet.
        case .done(stars: 0): EmptyView()
        case .done: CheckBadge(size: 24, color: KPColor.Brand.primary).overlay { Circle().strokeBorder(.white, lineWidth: 2) }
        case .current, .open: EmptyView()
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
    /// What opens it, while it's locked.
    let unlock: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                podium
                VStack(spacing: -10) {
                    AssetPlaceholder("icon-trophy-shield", systemIcon: "trophy.fill", height: 92)
                        .saturation(isLit ? 1 : 0.15)
                        .opacity(isLit ? 1 : 0.75)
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
            .overlay { if isLit { SparkleField(spots: [(0.16, 0.12, 14), (0.84, 0.1, 13), (0.24, 0.42, 9), (0.78, 0.44, 15)]) } }
        }
        .buttonStyle(KPPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.isOpen ? "Chapter \(chapter) trophy" : "Chapter \(chapter) trophy, locked")
        .accessibilityHint(unlock ?? "")
        .accessibilityAddTraits(.isButton)
    }

    /// Lit when it's won or up next. A chapter skipped at the start keeps its trophy in silver.
    private var isLit: Bool { state.isOpen && state != .done(stars: 0) }

    private var label: String {
        switch state {
        case .done(stars: 0): return "Chapter \(chapter)\nTrophy"
        case .done: return "Chapter \(chapter)\nComplete!"
        case .current: return "Win the\ntrophy"
        case .locked, .open: return "Chapter \(chapter)\nTrophy"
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
