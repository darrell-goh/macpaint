import Foundation

public struct PaintLayer: Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var visible: Bool
    public var opacity: Double
    public var buffer: PixelBuffer

    public init(id: UUID = UUID(), name: String, visible: Bool = true, opacity: Double = 1, buffer: PixelBuffer) {
        self.id = id
        self.name = name
        self.visible = visible
        self.opacity = opacity
        self.buffer = buffer
    }
}
