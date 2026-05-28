import AppKit
import Foundation
import UniformTypeIdentifiers

public enum ImageCodecError: Error, LocalizedError {
    case unsupportedFile
    case unreadableImage
    case encodingFailed

    public var errorDescription: String? {
        switch self {
        case .unsupportedFile: return "Unsupported file type."
        case .unreadableImage: return "The image could not be opened."
        case .encodingFailed: return "The image could not be encoded."
        }
    }
}

public enum ImageCodec {
    public static let imageExtensions = ["png", "jpg", "jpeg", "bmp", "gif", "tif", "tiff"]
    public static let projectExtension = "paintproj"

    public static func modelFromImage(at url: URL) throws -> CanvasModel {
        guard let image = NSImage(contentsOf: url), let buffer = PixelBuffer.from(nsImage: image) else {
            throw ImageCodecError.unreadableImage
        }
        var model = CanvasModel(width: buffer.width, height: buffer.height)
        model.backgroundVisible = false
        model.layers = [PaintLayer(name: url.deletingPathExtension().lastPathComponent, buffer: buffer)]
        model.activeLayerIndex = 0
        return model
    }

    public static func export(model: CanvasModel, to url: URL) throws {
        let ext = url.pathExtension.lowercased()
        let composited = model.composite()
        let data: Data?
        switch ext {
        case "png":
            data = composited.imageData(fileType: .png)
        case "jpg", "jpeg":
            data = composited.imageData(fileType: .jpeg, background: model.backgroundVisible ? model.backgroundColor : .white)
        case "bmp":
            data = composited.imageData(fileType: .bmp, background: model.backgroundVisible ? model.backgroundColor : .white)
        case "gif":
            data = composited.imageData(fileType: .gif, background: model.backgroundVisible ? model.backgroundColor : .white)
        case "tif", "tiff":
            data = composited.imageData(fileType: .tiff)
        default:
            throw ImageCodecError.unsupportedFile
        }
        guard let data else { throw ImageCodecError.encodingFailed }
        try data.write(to: url)
    }
}
