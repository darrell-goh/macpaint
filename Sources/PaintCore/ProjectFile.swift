import Foundation

public enum ProjectFileError: Error, LocalizedError {
    case invalidPackage
    case missingLayer
    case writeFailed

    public var errorDescription: String? {
        switch self {
        case .invalidPackage: return "Invalid Paint project package."
        case .missingLayer: return "A layer image is missing from the project."
        case .writeFailed: return "The project could not be written."
        }
    }
}

public struct ProjectFileManifest: Codable, Equatable {
    public struct LayerEntry: Codable, Equatable {
        public var id: UUID
        public var name: String
        public var visible: Bool
        public var opacity: Double
        public var fileName: String
    }

    public var format: String
    public var version: Int
    public var canvasWidth: Int
    public var canvasHeight: Int
    public var activeLayerIndex: Int
    public var backgroundColor: RGBAColor
    public var backgroundVisible: Bool
    public var layers: [LayerEntry]
}

public enum ProjectFile {
    public static let formatName = "PaintMacProject"
    public static let version = 1

    public static func save(_ model: CanvasModel, to url: URL) throws {
        let manager = FileManager.default
        if manager.fileExists(atPath: url.path) {
            try manager.removeItem(at: url)
        }
        try manager.createDirectory(at: url, withIntermediateDirectories: true)

        var entries: [ProjectFileManifest.LayerEntry] = []
        for (index, layer) in model.layers.enumerated() {
            let fileName = "layer-\(index)-\(layer.id.uuidString).png"
            guard let data = layer.buffer.pngData() else { throw ProjectFileError.writeFailed }
            try data.write(to: url.appendingPathComponent(fileName))
            entries.append(ProjectFileManifest.LayerEntry(
                id: layer.id,
                name: layer.name,
                visible: layer.visible,
                opacity: layer.opacity,
                fileName: fileName
            ))
        }

        let manifest = ProjectFileManifest(
            format: formatName,
            version: version,
            canvasWidth: model.width,
            canvasHeight: model.height,
            activeLayerIndex: model.activeLayerIndex,
            backgroundColor: model.backgroundColor,
            backgroundVisible: model.backgroundVisible,
            layers: entries
        )
        let data = try JSONEncoder.prettyPaint.encode(manifest)
        try data.write(to: url.appendingPathComponent("manifest.json"))
    }

    public static func load(from url: URL) throws -> CanvasModel {
        let manifestURL = url.appendingPathComponent("manifest.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw ProjectFileError.invalidPackage
        }
        let manifest = try JSONDecoder().decode(ProjectFileManifest.self, from: Data(contentsOf: manifestURL))
        guard manifest.format == formatName else { throw ProjectFileError.invalidPackage }

        var model = CanvasModel(width: manifest.canvasWidth, height: manifest.canvasHeight, backgroundColor: manifest.backgroundColor)
        model.backgroundVisible = manifest.backgroundVisible
        model.layers = try manifest.layers.map { entry in
            let layerURL = url.appendingPathComponent(entry.fileName)
            guard FileManager.default.fileExists(atPath: layerURL.path) else {
                throw ProjectFileError.missingLayer
            }
            let layerModel = try ImageCodec.modelFromImage(at: layerURL)
            var buffer = layerModel.layers[0].buffer
            if buffer.width != manifest.canvasWidth || buffer.height != manifest.canvasHeight {
                buffer = buffer.resized(to: manifest.canvasWidth, height: manifest.canvasHeight)
            }
            return PaintLayer(
                id: entry.id,
                name: entry.name,
                visible: entry.visible,
                opacity: entry.opacity,
                buffer: buffer
            )
        }
        if model.layers.isEmpty {
            model.layers = [PaintLayer(name: "Layer 1", buffer: PixelBuffer(width: model.width, height: model.height, fill: .clear))]
        }
        model.activeLayerIndex = min(max(0, manifest.activeLayerIndex), model.layers.count - 1)
        return model
    }
}

extension JSONEncoder {
    fileprivate static var prettyPaint: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
