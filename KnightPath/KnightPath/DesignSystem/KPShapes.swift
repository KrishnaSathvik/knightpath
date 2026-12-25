import SwiftUI

/// Five points with softened tips.
struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points = StarShape.points(in: rect)
        var path = Path()
        for index in points.indices {
            let point = points[index]
            let before = points[(index + points.count - 1) % points.count]
            let after = points[(index + 1) % points.count]
            let round: CGFloat = index.isMultiple(of: 2) ? 0.22 : 0.12
            let start = StarShape.mix(point, before, round), end = StarShape.mix(point, after, round)
            if index == 0 { path.move(to: start) } else { path.addLine(to: start) }
            path.addQuadCurve(to: end, control: point)
        }
        path.closeSubpath()
        return path
    }

    /// Tip, notch, tip, notch, clockwise from the top.
    static func points(in rect: CGRect) -> [CGPoint] {
        let center = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.045)
        let outer = min(rect.width, rect.height) * 0.54
        return (0..<10).map { index in
            let angle = CGFloat(index) * .pi / 5 - .pi / 2
            let reach = index.isMultiple(of: 2) ? outer : outer * 0.52
            return CGPoint(x: center.x + cos(angle) * reach, y: center.y + sin(angle) * reach)
        }
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}

struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let tips = [CGPoint(x: c.x, y: rect.minY), CGPoint(x: rect.maxX, y: c.y), CGPoint(x: c.x, y: rect.maxY), CGPoint(x: rect.minX, y: c.y)]
        var path = Path()
        path.move(to: tips[0])
        for index in 1...4 {
            path.addQuadCurve(to: tips[index % 4], control: c)
        }
        path.closeSubpath()
        return path
    }
}

/// A point-up hexagon with rounded corners.
struct HexagonShape: InsettableShape {
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: inset, dy: inset)
        let corners = [
            CGPoint(x: box.midX, y: box.minY), CGPoint(x: box.maxX, y: box.minY + box.height * 0.25),
            CGPoint(x: box.maxX, y: box.minY + box.height * 0.75), CGPoint(x: box.midX, y: box.maxY),
            CGPoint(x: box.minX, y: box.minY + box.height * 0.75), CGPoint(x: box.minX, y: box.minY + box.height * 0.25)
        ]
        let radius = min(box.width, box.height) * 0.11
        var path = Path()
        path.move(to: CGPoint(x: (corners[5].x + corners[0].x) / 2, y: (corners[5].y + corners[0].y) / 2))
        for index in corners.indices {
            path.addArc(tangent1End: corners[index], tangent2End: corners[(index + 1) % 6], radius: radius)
        }
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> HexagonShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}

/// A jigsaw piece: a knob on top and on the right, a bite out of the left.
struct PuzzleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }
        var path = Path()
        path.move(to: p(0.04, 0.24))
        path.addLine(to: p(0.27, 0.24))
        path.addCurve(to: p(0.53, 0.24), control1: p(0.13, -0.08), control2: p(0.67, -0.08))
        path.addLine(to: p(0.76, 0.24))
        path.addLine(to: p(0.76, 0.47))
        path.addCurve(to: p(0.76, 0.73), control1: p(1.08, 0.33), control2: p(1.08, 0.87))
        path.addLine(to: p(0.76, 0.97))
        path.addLine(to: p(0.04, 0.97))
        path.addLine(to: p(0.04, 0.73))
        path.addCurve(to: p(0.04, 0.47), control1: p(0.33, 0.85), control2: p(0.33, 0.35))
        path.closeSubpath()
        return path
    }
}

struct FlameShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }
        var path = Path()
        path.move(to: p(0.47, 0))
        path.addCurve(to: p(0.73, 0.38), control1: p(0.56, 0.13), control2: p(0.72, 0.2))
        path.addCurve(to: p(0.82, 0.25), control1: p(0.79, 0.35), control2: p(0.82, 0.31))
        path.addCurve(to: p(0.5, 1), control1: p(1.12, 0.6), control2: p(0.95, 1))
        path.addCurve(to: p(0.17, 0.36), control1: p(0.05, 1), control2: p(-0.08, 0.66))
        path.addCurve(to: p(0.3, 0.46), control1: p(0.19, 0.42), control2: p(0.24, 0.46))
        path.addCurve(to: p(0.47, 0), control1: p(0.28, 0.27), control2: p(0.47, 0.2))
        path.closeSubpath()
        return path
    }
}

/// A pawn's outline, for the difficulty row.
struct PawnShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * w, y: rect.minY + y * h) }
        var path = Path(ellipseIn: CGRect(x: rect.minX + w * 0.28, y: rect.minY, width: w * 0.44, height: h * 0.33))
        path.addRoundedRect(in: CGRect(x: rect.minX + w * 0.22, y: rect.minY + h * 0.31, width: w * 0.56, height: h * 0.08),
                            cornerSize: CGSize(width: h * 0.04, height: h * 0.04))
        path.move(to: p(0.36, 0.36))
        path.addQuadCurve(to: p(0.2, 0.8), control: p(0.37, 0.66))
        path.addLine(to: p(0.8, 0.8))
        path.addQuadCurve(to: p(0.64, 0.36), control: p(0.63, 0.66))
        path.closeSubpath()
        path.addRoundedRect(in: CGRect(x: rect.minX + w * 0.06, y: rect.minY + h * 0.8, width: w * 0.88, height: h * 0.2),
                            cornerSize: CGSize(width: h * 0.06, height: h * 0.06))
        return path
    }
}

/// One sword, point up, long enough to reach the corners of its frame when it is turned.
private struct SwordShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, top = rect.minY - rect.height * 0.14, h = rect.height * 1.28
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.midX + x * w, y: top + y * h) }
        var path = Path()
        path.addLines([p(0, 0), p(0.085, 0.1), p(0.085, 0.67), p(-0.085, 0.67), p(-0.085, 0.1)])
        path.closeSubpath()
        path.addRoundedRect(in: CGRect(x: rect.midX - w * 0.23, y: top + h * 0.68, width: w * 0.46, height: h * 0.075),
                            cornerSize: CGSize(width: w * 0.035, height: w * 0.035))
        path.addRect(CGRect(x: rect.midX - w * 0.05, y: top + h * 0.755, width: w * 0.1, height: h * 0.14))
        path.addEllipse(in: CGRect(x: rect.midX - w * 0.085, y: top + h * 0.87, width: w * 0.17, height: h * 0.12))
        return path
    }
}

struct CrossedSwords: View {
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            SwordShape().rotationEffect(.degrees(45))
            // A gap where the front blade crosses the back one.
            SwordShape().stroke(.black, lineWidth: size * 0.07).rotationEffect(.degrees(-45)).blendMode(.destinationOut)
            SwordShape().rotationEffect(.degrees(-45))
        }
        .frame(width: size, height: size)
        .padding(size * 0.06)
        .compositingGroup()
        .accessibilityHidden(true)
    }
}

/// A ribbon that bows upward a little in the middle.
struct RibbonShape: Shape {
    var bow: CGFloat = 0.12

    func path(in rect: CGRect) -> Path {
        let lift = rect.height * bow
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + lift))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + lift), control: CGPoint(x: rect.midX, y: rect.minY - lift))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.maxY - lift * 2))
        path.closeSubpath()
        return path
    }
}

/// The notched end that hangs behind a ribbon. Draws the left one; flip it for the right.
struct RibbonTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.16))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.minX + rect.width * 0.5, y: rect.minY + rect.height * 0.12))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY + rect.height * 0.12),
                          control: CGPoint(x: rect.minX + rect.width * 0.5, y: rect.maxY + rect.height * 0.1))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.26, y: rect.midY + rect.height * 0.12))
        path.closeSubpath()
        return path
    }
}

/// The dark underside where a ribbon turns back on itself.
struct FoldShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY)])
        path.closeSubpath()
        return path
    }
}

/// Faint floor tiles running away from the viewer.
struct FloorTiles: Shape {
    var columns = 8
    var rows = 3

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ column: Int, _ row: Int) -> CGPoint {
            let depth = CGFloat(row) / CGFloat(rows), reach = 0.62 + 0.38 * depth
            return CGPoint(x: rect.midX + (CGFloat(column) / CGFloat(columns) - 0.5) * rect.width * reach, y: rect.minY + rect.height * pow(depth, 1.3))
        }
        for row in 0..<rows {
            for column in 0..<columns where (row + column).isMultiple(of: 2) {
                path.addLines([point(column, row), point(column + 1, row), point(column + 1, row + 1), point(column, row + 1)])
                path.closeSubpath()
            }
        }
        return path
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines([CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY)])
        path.closeSubpath()
        return path
    }
}
