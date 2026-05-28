import AppKit
import CoreGraphics
import Foundation

public struct CanvasPoint: Codable, Equatable, Sendable {
    public var x: Int
    public var y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

public struct CanvasRect: Codable, Equatable, Sendable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = max(0, width)
        self.height = max(0, height)
    }

    public var isEmpty: Bool { width <= 0 || height <= 0 }
    public var maxX: Int { x + width }
    public var maxY: Int { y + height }
    public var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }

    public func contains(x px: Int, y py: Int) -> Bool {
        px >= x && py >= y && px < maxX && py < maxY
    }

    public func intersection(_ other: CanvasRect) -> CanvasRect {
        let nx = max(x, other.x)
        let ny = max(y, other.y)
        let mx = min(maxX, other.maxX)
        let my = min(maxY, other.maxY)
        return CanvasRect(x: nx, y: ny, width: max(0, mx - nx), height: max(0, my - ny))
    }

    public static func normalized(from start: CGPoint, to end: CGPoint) -> CanvasRect {
        let sx = Int(floor(min(start.x, end.x)))
        let sy = Int(floor(min(start.y, end.y)))
        let ex = Int(ceil(max(start.x, end.x)))
        let ey = Int(ceil(max(start.y, end.y)))
        return CanvasRect(x: sx, y: sy, width: max(1, ex - sx), height: max(1, ey - sy))
    }
}

public struct RGBAColor: Codable, Equatable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8
    public var a: UInt8

    public init(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(nsColor: NSColor) {
        let color = nsColor.usingColorSpace(.deviceRGB) ?? .black
        self.r = UInt8((color.redComponent * 255).rounded().clamped(to: 0...255))
        self.g = UInt8((color.greenComponent * 255).rounded().clamped(to: 0...255))
        self.b = UInt8((color.blueComponent * 255).rounded().clamped(to: 0...255))
        self.a = UInt8((color.alphaComponent * 255).rounded().clamped(to: 0...255))
    }

    public var nsColor: NSColor {
        NSColor(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }

    public var cgColor: CGColor { nsColor.cgColor }

    public func withAlpha(_ alpha: Double) -> RGBAColor {
        var copy = self
        copy.a = UInt8((alpha * 255).rounded().clamped(to: 0...255))
        return copy
    }

    public func distance(to other: RGBAColor) -> Double {
        let dr = Double(Int(r) - Int(other.r))
        let dg = Double(Int(g) - Int(other.g))
        let db = Double(Int(b) - Int(other.b))
        let da = Double(Int(a) - Int(other.a))
        return sqrt(dr * dr + dg * dg + db * db + da * da)
    }

    public func blended(over dst: RGBAColor) -> RGBAColor {
        let sa = Double(a) / 255
        let da = Double(dst.a) / 255
        let outA = sa + da * (1 - sa)
        guard outA > 0 else { return .clear }
        func channel(_ s: UInt8, _ d: UInt8) -> UInt8 {
            let value = (Double(s) * sa + Double(d) * da * (1 - sa)) / outA
            return UInt8(value.rounded().clamped(to: 0...255))
        }
        return RGBAColor(
            r: channel(r, dst.r),
            g: channel(g, dst.g),
            b: channel(b, dst.b),
            a: UInt8((outA * 255).rounded().clamped(to: 0...255))
        )
    }

    public static let clear = RGBAColor(r: 0, g: 0, b: 0, a: 0)
    public static let black = RGBAColor(r: 0, g: 0, b: 0)
    public static let white = RGBAColor(r: 255, g: 255, b: 255)
}

public enum PaintTool: String, Codable, CaseIterable, Sendable {
    case selectRect = "Select"
    case selectFreeform = "Freeform"
    case pencil = "Pencil"
    case brush = "Brush"
    case eraser = "Eraser"
    case fill = "Fill"
    case colorPicker = "Picker"
    case text = "Text"
    case magnifier = "Zoom"
    case line = "Line"
    case curve = "Curve"
    case rectangle = "Rectangle"
    case roundedRectangle = "Rounded Rect"
    case oval = "Oval"
    case polygon = "Polygon"
    case triangle = "Triangle"
    case rightTriangle = "Right Triangle"
    case diamond = "Diamond"
    case pentagon = "Pentagon"
    case hexagon = "Hexagon"
    case arrowLeft = "Left Arrow"
    case arrowRight = "Right Arrow"
    case arrowUp = "Up Arrow"
    case arrowDown = "Down Arrow"
    case star4 = "4-Point Star"
    case star5 = "5-Point Star"
    case callout = "Callout"
    case heart = "Heart"
    case lightning = "Lightning"

    public var isShape: Bool {
        switch self {
        case .line, .curve, .rectangle, .roundedRectangle, .oval, .polygon, .triangle, .rightTriangle,
             .diamond, .pentagon, .hexagon, .arrowLeft, .arrowRight, .arrowUp, .arrowDown, .star4,
             .star5, .callout, .heart, .lightning:
            return true
        default:
            return false
        }
    }
}

public enum BrushKind: String, Codable, CaseIterable, Sendable {
    case brush
    case calligraphy
    case marker
    case airbrush
    case watercolor
    case oil
}

public enum FillStyle: String, Codable, CaseIterable, Sendable {
    case none
    case solid
}

public enum OutlineStyle: String, Codable, CaseIterable, Sendable {
    case none
    case solid
}

extension BinaryFloatingPoint {
    fileprivate func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
