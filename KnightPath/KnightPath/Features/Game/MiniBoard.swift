import ChessKit
import SwiftUI

/// A still picture of a position, with an optional arrow. Can show just the part that matters.
struct MiniBoard: View {
    let fen: String
    var arrow: String?
    var arrowColor = KPColor.success
    var theme = BoardTheme.meadow
    var isFlipped = false
    /// Columns and rows to show around the arrow or `focus`; nil shows all 64 squares.
    var window: (columns: Int, rows: Int)?
    var focus: [String] = []

    var body: some View {
        let columns = window?.columns ?? 8, rows = window?.rows ?? 8
        let corner = origin(columns, rows)
        let position = Position(fen: fen) ?? .standard
        GeometryReader { proxy in
            let cell = proxy.size.width / CGFloat(columns)
            ZStack(alignment: .topLeading) {
                BoardSquares(columns: columns, rows: rows, firstIsLight: (corner.column + corner.row).isMultiple(of: 2), theme: theme)
                if let arrow, let ends = ends(arrow) {
                    let to = place(ends.to, corner, cell)
                    Circle().fill(arrowColor.opacity(0.4)).frame(width: cell, height: cell).position(to)
                    Circle().strokeBorder(arrowColor, lineWidth: max(1.5, cell * 0.08)).frame(width: cell * 1.1, height: cell * 1.1).position(to)
                }
                ForEach(position.pieces, id: \.square) { piece in
                    PieceImage(piece: piece)
                        .frame(width: cell * 0.96, height: cell * 0.96)
                        .position(place(piece.square, corner, cell))
                }
                if let arrow, let ends = ends(arrow) {
                    ArrowShape(from: place(ends.from, corner, cell), to: place(ends.to, corner, cell), width: cell * 0.14)
                        .fill(arrowColor)
                }
            }
        }
        .aspectRatio(CGFloat(columns) / CGFloat(rows), contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(theme.dark.opacity(0.5), lineWidth: 1) }
        .accessibilityHidden(true)
    }

    private func ends(_ uci: String) -> (from: Square, to: Square)? {
        guard let from = Square.fromUCI(uci.prefix(2)), let to = Square.fromUCI(uci.dropFirst(2).prefix(2)) else { return nil }
        return (from, to)
    }

    /// Screen column and row, counted from the top left of the full board.
    private func spot(_ square: Square) -> (column: Int, row: Int) {
        isFlipped ? (7 - square.column, square.row) : (square.column, 7 - square.row)
    }

    private func origin(_ columns: Int, _ rows: Int) -> (column: Int, row: Int) {
        var squares = focus.compactMap { Square.fromUCI($0) }
        if let arrow, let ends = ends(arrow) { squares += [ends.from, ends.to] }
        guard window != nil, !squares.isEmpty else { return (0, 0) }
        let spots = squares.map(spot)
        func start(_ values: [Int], _ length: Int) -> Int {
            let middle = ((values.min() ?? 0) + (values.max() ?? 0)) / 2
            return max(0, min(8 - length, middle - length / 2))
        }
        return (start(spots.map(\.column), columns), start(spots.map(\.row), rows))
    }

    private func place(_ square: Square, _ corner: (column: Int, row: Int), _ cell: CGFloat) -> CGPoint {
        let at = spot(square)
        return CGPoint(x: (CGFloat(at.column - corner.column) + 0.5) * cell, y: (CGFloat(at.row - corner.row) + 0.5) * cell)
    }
}
