import Foundation

public struct SelectionMask: Equatable, Sendable {
    public var bounds: CanvasRect
    public var alpha: [UInt8]?

    public init(bounds: CanvasRect, alpha: [UInt8]? = nil) {
        self.bounds = bounds
        self.alpha = alpha
    }

    public func allows(canvasX x: Int, canvasY y: Int) -> Bool {
        guard bounds.contains(x: x, y: y) else { return false }
        guard let alpha else { return true }
        let lx = x - bounds.x
        let ly = y - bounds.y
        let idx = ly * bounds.width + lx
        return idx >= 0 && idx < alpha.count && alpha[idx] > 0
    }
}

public struct SelectionModel: Equatable, Sendable {
    public var mask: SelectionMask
    public var floatingBuffer: PixelBuffer?
    public var transparentSelection: Bool
    public var transparentColor: RGBAColor

    public init(
        mask: SelectionMask,
        floatingBuffer: PixelBuffer? = nil,
        transparentSelection: Bool = false,
        transparentColor: RGBAColor = .white
    ) {
        self.mask = mask
        self.floatingBuffer = floatingBuffer
        self.transparentSelection = transparentSelection
        self.transparentColor = transparentColor
    }

    public var bounds: CanvasRect {
        get { mask.bounds }
        set { mask.bounds = newValue }
    }

    public var isFloating: Bool { floatingBuffer != nil }
}
