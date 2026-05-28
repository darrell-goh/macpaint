import CoreGraphics
import Foundation

public enum ShapeFactory {
    public static func path(for tool: PaintTool, in rect: CanvasRect) -> CGPath {
        let path = CGMutablePath()
        let r = rect.cgRect
        let minX = r.minX
        let minY = r.minY
        let midX = r.midX
        let midY = r.midY
        let maxX = r.maxX
        let maxY = r.maxY

        switch tool {
        case .line:
            path.move(to: CGPoint(x: minX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: maxY))
        case .curve:
            path.move(to: CGPoint(x: minX, y: maxY))
            path.addCurve(
                to: CGPoint(x: maxX, y: minY),
                control1: CGPoint(x: minX, y: midY),
                control2: CGPoint(x: maxX, y: midY)
            )
        case .rectangle:
            path.addRect(r)
        case .roundedRectangle:
            path.addRoundedRect(in: r, cornerWidth: min(r.width, r.height) * 0.18, cornerHeight: min(r.width, r.height) * 0.18)
        case .oval:
            path.addEllipse(in: r)
        case .polygon, .hexagon:
            addRegularPolygon(path, sides: 6, rect: r, rotation: .pi / 6)
        case .triangle:
            path.move(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: maxY))
            path.addLine(to: CGPoint(x: minX, y: maxY))
            path.closeSubpath()
        case .rightTriangle:
            path.move(to: CGPoint(x: minX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: maxY))
            path.addLine(to: CGPoint(x: minX, y: maxY))
            path.closeSubpath()
        case .diamond:
            path.move(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: midY))
            path.addLine(to: CGPoint(x: midX, y: maxY))
            path.addLine(to: CGPoint(x: minX, y: midY))
            path.closeSubpath()
        case .pentagon:
            addRegularPolygon(path, sides: 5, rect: r, rotation: -.pi / 2)
        case .arrowLeft:
            addArrow(path, rect: r, direction: .left)
        case .arrowRight:
            addArrow(path, rect: r, direction: .right)
        case .arrowUp:
            addArrow(path, rect: r, direction: .up)
        case .arrowDown:
            addArrow(path, rect: r, direction: .down)
        case .star4:
            addStar(path, points: 4, rect: r)
        case .star5:
            addStar(path, points: 5, rect: r)
        case .callout:
            path.addRoundedRect(in: CGRect(x: minX, y: minY, width: r.width, height: r.height * 0.78), cornerWidth: 10, cornerHeight: 10)
            path.move(to: CGPoint(x: midX - r.width * 0.12, y: minY + r.height * 0.78))
            path.addLine(to: CGPoint(x: midX, y: maxY))
            path.addLine(to: CGPoint(x: midX + r.width * 0.08, y: minY + r.height * 0.78))
            path.closeSubpath()
        case .heart:
            path.move(to: CGPoint(x: midX, y: maxY))
            path.addCurve(to: CGPoint(x: minX, y: midY), control1: CGPoint(x: midX - r.width * 0.45, y: maxY - r.height * 0.25), control2: CGPoint(x: minX, y: maxY - r.height * 0.1))
            path.addCurve(to: CGPoint(x: midX, y: minY + r.height * 0.25), control1: CGPoint(x: minX, y: minY + r.height * 0.05), control2: CGPoint(x: midX - r.width * 0.25, y: minY))
            path.addCurve(to: CGPoint(x: maxX, y: midY), control1: CGPoint(x: midX + r.width * 0.25, y: minY), control2: CGPoint(x: maxX, y: minY + r.height * 0.05))
            path.addCurve(to: CGPoint(x: midX, y: maxY), control1: CGPoint(x: maxX, y: maxY - r.height * 0.1), control2: CGPoint(x: midX + r.width * 0.45, y: maxY - r.height * 0.25))
            path.closeSubpath()
        case .lightning:
            path.move(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: minX + r.width * 0.38, y: midY))
            path.addLine(to: CGPoint(x: midX + r.width * 0.05, y: midY))
            path.addLine(to: CGPoint(x: minX + r.width * 0.33, y: maxY))
            path.addLine(to: CGPoint(x: maxX, y: midY - r.height * 0.1))
            path.addLine(to: CGPoint(x: midX + r.width * 0.12, y: midY - r.height * 0.1))
            path.closeSubpath()
        default:
            path.addRect(r)
        }
        return path
    }

    private enum Direction { case left, right, up, down }

    private static func addRegularPolygon(_ path: CGMutablePath, sides: Int, rect: CGRect, rotation: CGFloat) {
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        for i in 0..<sides {
            let angle = rotation + CGFloat(i) * 2 * .pi / CGFloat(sides)
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
    }

    private static func addStar(_ path: CGMutablePath, points: Int, rect: CGRect) {
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.45
        let center = CGPoint(x: rect.midX, y: rect.midY)
        for i in 0..<(points * 2) {
            let radius = i.isMultiple(of: 2) ? outer : inner
            let angle = -.pi / 2 + CGFloat(i) * .pi / CGFloat(points)
            let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
    }

    private static func addArrow(_ path: CGMutablePath, rect: CGRect, direction: Direction) {
        let minX = rect.minX, maxX = rect.maxX, minY = rect.minY, maxY = rect.maxY
        let midX = rect.midX, midY = rect.midY
        switch direction {
        case .right:
            path.move(to: CGPoint(x: minX, y: minY + rect.height * 0.25))
            path.addLine(to: CGPoint(x: midX, y: minY + rect.height * 0.25))
            path.addLine(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: midY))
            path.addLine(to: CGPoint(x: midX, y: maxY))
            path.addLine(to: CGPoint(x: midX, y: maxY - rect.height * 0.25))
            path.addLine(to: CGPoint(x: minX, y: maxY - rect.height * 0.25))
        case .left:
            path.move(to: CGPoint(x: maxX, y: minY + rect.height * 0.25))
            path.addLine(to: CGPoint(x: midX, y: minY + rect.height * 0.25))
            path.addLine(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: minX, y: midY))
            path.addLine(to: CGPoint(x: midX, y: maxY))
            path.addLine(to: CGPoint(x: midX, y: maxY - rect.height * 0.25))
            path.addLine(to: CGPoint(x: maxX, y: maxY - rect.height * 0.25))
        case .up:
            path.move(to: CGPoint(x: minX + rect.width * 0.25, y: maxY))
            path.addLine(to: CGPoint(x: minX + rect.width * 0.25, y: midY))
            path.addLine(to: CGPoint(x: minX, y: midY))
            path.addLine(to: CGPoint(x: midX, y: minY))
            path.addLine(to: CGPoint(x: maxX, y: midY))
            path.addLine(to: CGPoint(x: maxX - rect.width * 0.25, y: midY))
            path.addLine(to: CGPoint(x: maxX - rect.width * 0.25, y: maxY))
        case .down:
            path.move(to: CGPoint(x: minX + rect.width * 0.25, y: minY))
            path.addLine(to: CGPoint(x: minX + rect.width * 0.25, y: midY))
            path.addLine(to: CGPoint(x: minX, y: midY))
            path.addLine(to: CGPoint(x: midX, y: maxY))
            path.addLine(to: CGPoint(x: maxX, y: midY))
            path.addLine(to: CGPoint(x: maxX - rect.width * 0.25, y: midY))
            path.addLine(to: CGPoint(x: maxX - rect.width * 0.25, y: minY))
        }
        path.closeSubpath()
    }
}
