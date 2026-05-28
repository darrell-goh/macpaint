import AppKit
import Foundation

public struct ClipboardPayload: Equatable {
    public var image: PixelBuffer
    public var bounds: CanvasRect?

    public init(image: PixelBuffer, bounds: CanvasRect? = nil) {
        self.image = image
        self.bounds = bounds
    }
}

public enum PaintPasteboard {
    public static func write(_ payload: ClipboardPayload) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([payload.image.nsImage()])
    }

    public static func readImage() -> PixelBuffer? {
        let pasteboard = NSPasteboard.general
        if let image = NSImage(pasteboard: pasteboard) {
            return PixelBuffer.from(nsImage: image)
        }
        if let data = pasteboard.data(forType: .png), let image = NSImage(data: data) {
            return PixelBuffer.from(nsImage: image)
        }
        if let data = pasteboard.data(forType: .tiff), let image = NSImage(data: data) {
            return PixelBuffer.from(nsImage: image)
        }
        return nil
    }
}
