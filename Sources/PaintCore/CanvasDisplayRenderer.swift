import AppKit
import CoreGraphics

public enum CanvasDisplayRenderer {
    public static func draw(_ buffer: PixelBuffer, in rect: CGRect, zoom: CGFloat) {
        guard let cgImage = buffer.cgImage() else { return }
        let image = NSImage(cgImage: cgImage, size: CGSize(width: buffer.width, height: buffer.height))
        let graphicsContext = NSGraphicsContext.current
        let previousInterpolation = graphicsContext?.imageInterpolation
        graphicsContext?.imageInterpolation = zoom >= 4 ? .none : .high
        image.draw(
            in: rect,
            from: CGRect(x: 0, y: 0, width: buffer.width, height: buffer.height),
            operation: .sourceOver,
            fraction: 1,
            respectFlipped: true,
            hints: nil
        )
        if let previousInterpolation {
            graphicsContext?.imageInterpolation = previousInterpolation
        }
    }
}
