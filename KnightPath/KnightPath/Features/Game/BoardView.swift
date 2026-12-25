import ChessKit
import SwiftUI

/// The playing board: tap or drag to move, with coordinates along the left and bottom edges.
struct BoardView: View {
    let game: GameViewModel
    var isFlipped = false
    var theme = BoardTheme.meadow
    var hint: HintSystem.Hint?
    /// One square to ring, for puzzle hints.
    var ringed: String?

    @State private var drag: Drag?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Drag: Equatable {
        let id: Int
        let from: Square
        var location: CGPoint
        var hasMoved = false
        let wasSelected: Bool
    }

    /// Room for the coordinates.
    private static let gutter: CGFloat = 15

    var body: some View {
        GeometryReader { proxy in
            let cell = (proxy.size.width - Self.gutter) / 8
            ZStack(alignment: .topLeading) {
                coordinates(cell)
                board(cell)
                    .frame(width: cell * 8, height: cell * 8)
                    .offset(x: Self.gutter)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Board

    private func board(_ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            BoardSquares(columns: 8, rows: 8, firstIsLight: true, theme: theme)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                .shadow(color: KPColor.Brand.deep.opacity(0.15), radius: 4, y: 2)
            highlights(cell)
            if let hint { hintArrow(hint, cell) }
            ForEach(game.pieces) { item in piece(item, cell) }
            touchTargets(cell)
        }
        .contentShape(Rectangle())
        .gesture(touch(cell))
    }

    @ViewBuilder
    private func highlights(_ cell: CGFloat) -> some View {
        if let last = game.lastMove {
            ForEach([last.from, last.to], id: \.self) { square in
                Rectangle().fill(KPColor.Board.lastMove.opacity(0.55))
                    .frame(width: cell, height: cell)
                    .position(center(square, cell))
            }
        }
        if game.gameState.isCheck, let king = game.pieces.first(where: { $0.piece.kind == .king && $0.piece.side == game.currentPlayer }) {
            Rectangle()
                .fill(RadialGradient(colors: [KPColor.danger, KPColor.danger.opacity(0)], center: .center, startRadius: 0, endRadius: cell * 0.7))
                .frame(width: cell, height: cell)
                .position(center(king.square, cell))
        }
        if let selected = game.selectedSquare {
            Ellipse()
                .fill(KPColor.primaryFill)
                .overlay { Ellipse().strokeBorder(.white, lineWidth: 2) }
                .shadow(color: KPColor.Brand.primary.opacity(0.7), radius: 6)
                .frame(width: cell * 0.98, height: cell * 0.42)
                .position(x: center(selected, cell).x, y: center(selected, cell).y + cell * 0.32)
        }
        ForEach(game.legalMoves, id: \.self) { target in
            if game.gameState.piece(at: target) == nil {
                Circle().fill(KPColor.primaryFill)
                    .frame(width: cell * 0.2, height: cell * 0.2)
                    .position(center(target, cell))
            } else {
                ring(KPColor.Accent.gold, at: target, cell)
            }
        }
        if let over = hovered(cell) { ring(KPColor.Accent.gold, at: over, cell) }
        if let ringed = ringed.flatMap({ Square.fromUCI($0) }) { ring(KPColor.Brand.primary, at: ringed, cell) }
    }

    private func ring(_ color: Color, at square: Square, _ cell: CGFloat) -> some View {
        Circle()
            .strokeBorder(color, lineWidth: 3)
            .frame(width: cell * 0.94, height: cell * 0.94)
            .position(center(square, cell))
    }

    private func hintArrow(_ hint: HintSystem.Hint, _ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if let from = Square.fromUCI(hint.from), let to = Square.fromUCI(hint.to) {
                ArrowShape(from: center(from, cell), to: center(to, cell), width: cell * 0.16)
                    .fill(KPColor.Accent.gold.opacity(0.9))
                ring(KPColor.Accent.gold, at: to, cell)
            }
        }
        .transition(.opacity)
    }

    private func piece(_ item: BoardPiece, _ cell: CGFloat) -> some View {
        let isDragged = drag?.id == item.id && drag?.hasMoved == true
        let isLifted = isDragged || game.selectedSquare == item.square
        let home = center(item.square, cell)
        return PieceImage(piece: item.piece)
            .frame(width: cell * 0.95, height: cell * 0.95)
            .scaleEffect(isDragged ? 1.35 : isLifted ? 1.12 : 1, anchor: .bottom)
            .shadow(color: .black.opacity(isLifted ? 0.35 : 0.2), radius: isLifted ? 5 : 1, y: isLifted ? 5 : 1)
            .position(isDragged ? CGPoint(x: drag?.location.x ?? home.x, y: (drag?.location.y ?? home.y) - cell * 0.5) : home)
            .zIndex(isLifted ? 2 : 0)
            .animation(isDragged || reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: item.square)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.7), value: isLifted)
            .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
            .accessibilityHidden(true)
    }

    // MARK: - Touch

    private func touch(_ cell: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if drag == nil {
                    guard let start = square(at: value.startLocation, cell), game.canPickUp(start),
                          let item = game.pieces.first(where: { $0.square == start }) else { return }
                    let wasSelected = game.selectedSquare == start
                    if !wasSelected {
                        game.select(start)
                        HapticsService.shared.tick()
                    }
                    drag = Drag(id: item.id, from: start, location: value.location, wasSelected: wasSelected)
                }
                drag?.location = value.location
                if hypot(value.translation.width, value.translation.height) > 8 { drag?.hasMoved = true }
            }
            .onEnded { value in
                let held = drag
                drag = nil
                let target = square(at: value.location, cell)
                guard let held else {
                    if let target, target == square(at: value.startLocation, cell) { game.tap(target) }
                    return
                }
                if held.hasMoved {
                    if let target, game.legalMoves.contains(target) {
                        game.apply(.play(from: held.from, to: target))
                    } else if target != held.from {
                        game.deselect()
                    }
                } else if held.wasSelected {
                    game.deselect()
                }
            }
    }

    private func hovered(_ cell: CGFloat) -> Square? {
        guard let drag, drag.hasMoved, let square = square(at: drag.location, cell), game.legalMoves.contains(square) else { return nil }
        return square
    }

    /// Invisible squares that VoiceOver can read and press.
    private func touchTargets(_ cell: CGFloat) -> some View {
        ForEach(Square.allCases, id: \.self) { square in
            Color.clear
                .frame(width: cell, height: cell)
                .accessibilityElement()
                .accessibilityLabel(spoken(square))
                .accessibilityAddTraits(game.selectedSquare == square ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { game.tap(square) }
                // Last, so each square reports its own place and not the whole board.
                .position(center(square, cell))
        }
        .allowsHitTesting(false)
    }

    private func spoken(_ square: Square) -> String {
        var words = square.notation
        if let piece = game.gameState.piece(at: square) { words += ", \(piece.side.name) \(piece.kind.spokenName)" }
        if game.legalMoves.contains(square) { words += ", can move here" }
        return words
    }

    // MARK: - Geometry

    private func center(_ square: Square, _ cell: CGFloat) -> CGPoint {
        let column = isFlipped ? 7 - square.column : square.column
        let row = isFlipped ? square.row : 7 - square.row
        return CGPoint(x: (CGFloat(column) + 0.5) * cell, y: (CGFloat(row) + 0.5) * cell)
    }

    private func square(at point: CGPoint, _ cell: CGFloat) -> Square? {
        guard point.x >= 0, point.y >= 0 else { return nil }
        let column = Int(point.x / cell), row = Int(point.y / cell)
        return Square.at(column: isFlipped ? 7 - column : column, row: isFlipped ? row : 7 - row)
    }

    private func coordinates(_ cell: CGFloat) -> some View {
        ForEach(0..<8, id: \.self) { index in
            let rank = isFlipped ? index + 1 : 8 - index
            let file = Array("abcdefgh")[isFlipped ? 7 - index : index]
            Text("\(rank)")
                .position(x: Self.gutter / 2 - 2, y: (CGFloat(index) + 0.5) * cell)
            Text(String(file))
                .position(x: Self.gutter + (CGFloat(index) + 0.5) * cell, y: cell * 8 + Self.gutter / 2 + 2)
        }
        .font(.system(size: 11, weight: .medium, design: .rounded))
        .foregroundStyle(KPColor.Text.primary)
        .accessibilityHidden(true)
    }
}

/// A checkerboard, any size.
struct BoardSquares: View {
    var columns = 8
    var rows = 8
    /// Whether the top-left square is light.
    var firstIsLight = true
    var theme = BoardTheme.meadow

    var body: some View {
        Canvas { canvas, size in
            let width = size.width / CGFloat(columns), height = size.height / CGFloat(rows)
            canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(theme.light))
            for row in 0..<rows {
                for column in 0..<columns where ((row + column) % 2 == 0) != firstIsLight {
                    let box = CGRect(x: CGFloat(column) * width, y: CGFloat(row) * height, width: width, height: height)
                    canvas.fill(Path(box), with: .color(theme.dark))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct PieceImage: View {
    let side: PieceColor
    let kind: Piece.Kind

    init(piece: Piece) {
        side = piece.side
        kind = piece.kind
    }

    init(side: PieceColor, kind: Piece.Kind) {
        self.side = side
        self.kind = kind
    }

    var body: some View {
        AssetPlaceholder("piece-\(side == .white ? "w" : "b")-\(kind.spokenName)", systemIcon: "circle.fill")
    }
}

struct ArrowShape: Shape {
    let from: CGPoint
    let to: CGPoint
    let width: CGFloat

    func path(in rect: CGRect) -> Path {
        let length = hypot(to.x - from.x, to.y - from.y)
        guard length > 0 else { return Path() }
        let head = min(width * 2.4, length * 0.6), body = length - head
        var path = Path()
        path.addLines([
            CGPoint(x: 0, y: -width / 2), CGPoint(x: body, y: -width / 2), CGPoint(x: body, y: -width * 1.3), CGPoint(x: length, y: 0),
            CGPoint(x: body, y: width * 1.3), CGPoint(x: body, y: width / 2), CGPoint(x: 0, y: width / 2)
        ])
        path.closeSubpath()
        return path.applying(CGAffineTransform(translationX: from.x, y: from.y).rotated(by: atan2(to.y - from.y, to.x - from.x)))
    }
}
