import AppKit
import Foundation

public struct CanvasModel: Equatable, Sendable {
    public var width: Int
    public var height: Int
    public var layers: [PaintLayer]
    public var activeLayerIndex: Int
    public var backgroundColor: RGBAColor
    public var backgroundVisible: Bool
    public var selection: SelectionModel?
    public var settings: ToolSettings

    public init(width: Int = 960, height: Int = 640, backgroundColor: RGBAColor = .white) {
        self.width = max(1, width)
        self.height = max(1, height)
        self.backgroundColor = backgroundColor
        self.backgroundVisible = true
        self.layers = [
            PaintLayer(name: "Layer 1", buffer: PixelBuffer(width: self.width, height: self.height, fill: .clear))
        ]
        self.activeLayerIndex = 0
        self.selection = nil
        self.settings = ToolSettings()
    }

    public var activeLayer: PaintLayer {
        get { layers[safe: activeLayerIndex] ?? layers[0] }
        set {
            let idx = min(max(activeLayerIndex, 0), layers.count - 1)
            layers[idx] = newValue
        }
    }

    public mutating func commitFloatingSelection() {
        guard let selection, let floating = selection.floatingBuffer else { return }
        activeLayer.buffer.blend(buffer: floating, atX: selection.bounds.x, y: selection.bounds.y, mask: selection.mask)
        self.selection = nil
    }

    public func composite(includeSelection: Bool = true, visibleOnly: Bool = true) -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height, fill: backgroundVisible ? backgroundColor : .clear)
        for layer in layers where !visibleOnly || layer.visible {
            var buffer = layer.buffer
            if layer.opacity < 1 {
                buffer.applyOpacity(layer.opacity)
            }
            out.blend(buffer: buffer, atX: 0, y: 0)
        }
        if includeSelection, let selection, let floating = selection.floatingBuffer {
            var buffer = floating
            if selection.transparentSelection {
                buffer.makeColorTransparent(selection.transparentColor)
            }
            out.blend(buffer: buffer, atX: selection.bounds.x, y: selection.bounds.y, mask: selection.mask)
        }
        return out
    }

    public func activeLayerSelectionImage() -> PixelBuffer {
        guard let selection else {
            return activeLayer.buffer
        }
        return maskedSelectionImage(from: activeLayer.buffer, selection: selection)
    }

    public func visibleSelectionImage() -> PixelBuffer {
        guard let selection else {
            return composite()
        }
        return maskedSelectionImage(from: composite(), selection: selection)
    }

    public mutating func cutSelection(copyVisible: Bool = false) -> PixelBuffer? {
        guard let selection else { return nil }
        let payload = copyVisible ? visibleSelectionImage() : activeLayerSelectionImage()
        activeLayer.buffer.clear(rect: selection.bounds, mask: selection.mask)
        self.selection = nil
        return payload
    }

    public mutating func deleteSelection() {
        if selection?.isFloating == true {
            selection = nil
        } else if let selection {
            activeLayer.buffer.clear(rect: selection.bounds, mask: selection.mask)
            self.selection = nil
        }
    }

    public mutating func paste(_ buffer: PixelBuffer, at point: CanvasPoint? = nil) {
        commitFloatingSelection()
        let x = point?.x ?? min(20, max(0, width - buffer.width))
        let y = point?.y ?? min(20, max(0, height - buffer.height))
        selection = SelectionModel(
            mask: SelectionMask(bounds: CanvasRect(x: x, y: y, width: buffer.width, height: buffer.height)),
            floatingBuffer: buffer,
            transparentSelection: settings.transparentSelection,
            transparentColor: settings.secondaryColor
        )
    }

    public mutating func select(rect: CanvasRect) {
        commitFloatingSelection()
        selection = SelectionModel(
            mask: SelectionMask(bounds: rect.intersection(canvasBounds)),
            transparentSelection: settings.transparentSelection,
            transparentColor: settings.secondaryColor
        )
    }

    public mutating func select(mask: SelectionMask) {
        commitFloatingSelection()
        let bounds = mask.bounds.intersection(canvasBounds)
        guard !bounds.isEmpty else {
            selection = nil
            return
        }
        var clippedMask = mask
        if clippedMask.bounds != bounds {
            clippedMask = SelectionMask(bounds: bounds)
        }
        selection = SelectionModel(
            mask: clippedMask,
            transparentSelection: settings.transparentSelection,
            transparentColor: settings.secondaryColor
        )
    }

    public mutating func selectAll() {
        select(rect: canvasBounds)
    }

    public mutating func cropToSelection() {
        guard let selection else { return }
        let rect = selection.bounds.intersection(canvasBounds)
        guard !rect.isEmpty else { return }
        width = rect.width
        height = rect.height
        for i in layers.indices {
            layers[i].buffer = layers[i].buffer.cropped(to: rect)
        }
        self.selection = nil
    }

    public mutating func resizeImage(width newWidth: Int, height newHeight: Int) {
        commitFloatingSelection()
        width = max(1, newWidth)
        height = max(1, newHeight)
        for i in layers.indices {
            layers[i].buffer = layers[i].buffer.resized(to: width, height: height)
        }
    }

    public mutating func resizeCanvas(width newWidth: Int, height newHeight: Int) {
        commitFloatingSelection()
        let nw = max(1, newWidth)
        let nh = max(1, newHeight)
        for i in layers.indices {
            var next = PixelBuffer(width: nw, height: nh, fill: .clear)
            next.blend(buffer: layers[i].buffer, atX: 0, y: 0)
            layers[i].buffer = next
        }
        width = nw
        height = nh
    }

    public mutating func skewImage(horizontalDegrees: Double, verticalDegrees: Double) {
        commitFloatingSelection()
        let transformed = layers.map { $0.buffer.skewed(horizontalDegrees: horizontalDegrees, verticalDegrees: verticalDegrees) }
        width = transformed.map(\.width).max() ?? width
        height = transformed.map(\.height).max() ?? height
        for i in layers.indices {
            var next = PixelBuffer(width: width, height: height, fill: .clear)
            next.blend(buffer: transformed[i], atX: 0, y: 0)
            layers[i].buffer = next
        }
    }

    public mutating func rotateRight() { transformSelectionOrLayers { $0.rotatedRight() } }
    public mutating func rotateLeft() { transformSelectionOrLayers { $0.rotatedLeft() } }
    public mutating func rotate180() { transformSelectionOrLayers { $0.rotated180() } }
    public mutating func flipHorizontal() { transformSelectionOrLayers { $0.flippedHorizontal() } }
    public mutating func flipVertical() { transformSelectionOrLayers { $0.flippedVertical() } }

    public mutating func drawLine(from start: CGPoint, to end: CGPoint) {
        commitFloatingSelection()
        let erasing = settings.tool == .eraser
        let color = erasing ? .clear : settings.primaryColor
        if settings.tool == .brush {
            activeLayer.buffer.drawBrushLine(
                from: start,
                to: end,
                color: color,
                width: settings.activeStrokeWidth,
                kind: settings.brushKind,
                opacity: settings.opacity
            )
        } else {
            activeLayer.buffer.drawLine(
                from: start,
                to: end,
                color: color,
                width: settings.activeStrokeWidth,
                opacity: erasing ? 1 : settings.opacity,
                erasing: erasing
            )
        }
    }

    public mutating func drawShape(tool: PaintTool, from start: CGPoint, to end: CGPoint) {
        commitFloatingSelection()
        let rect = CanvasRect.normalized(from: start, to: end)
        let path = ShapeFactory.path(for: tool, in: rect)
        let stroke = settings.outlineStyle == .solid ? settings.primaryColor : nil
        let fill = settings.fillStyle == .solid ? settings.secondaryColor : nil
        activeLayer.buffer.drawPath(path, stroke: stroke, fill: fill, lineWidth: CGFloat(settings.strokeWidth), opacity: settings.opacity)
    }

    public mutating func fill(at point: CanvasPoint) {
        commitFloatingSelection()
        let mask = selection?.mask
        activeLayer.buffer.floodFill(
            startX: point.x,
            startY: point.y,
            replacement: settings.primaryColor,
            tolerancePercent: settings.fillTolerance,
            mask: mask
        )
    }

    public func color(at point: CanvasPoint, visible: Bool = true) -> RGBAColor {
        let source = visible ? composite() : activeLayer.buffer
        return source.colorAt(x: point.x, y: point.y)
    }

    public mutating func drawText(_ text: String, in rect: CanvasRect) {
        commitFloatingSelection()
        activeLayer.buffer.drawText(
            text,
            in: rect,
            attributes: settings.textAttributes(),
            background: settings.textOpaqueBackground ? settings.secondaryColor : nil
        )
    }

    public mutating func addLayer(name: String? = nil) {
        commitFloatingSelection()
        let layerName = name ?? "Layer \(layers.count + 1)"
        layers.insert(PaintLayer(name: layerName, buffer: PixelBuffer(width: width, height: height, fill: .clear)), at: activeLayerIndex + 1)
        activeLayerIndex += 1
    }

    public mutating func duplicateLayer() {
        commitFloatingSelection()
        var copy = activeLayer
        copy.id = UUID()
        copy.name += " copy"
        layers.insert(copy, at: activeLayerIndex + 1)
        activeLayerIndex += 1
    }

    public mutating func deleteLayer() {
        commitFloatingSelection()
        guard layers.count > 1 else {
            activeLayer.buffer = PixelBuffer(width: width, height: height, fill: .clear)
            return
        }
        layers.remove(at: activeLayerIndex)
        activeLayerIndex = min(activeLayerIndex, layers.count - 1)
    }

    public mutating func moveLayerUp() {
        guard activeLayerIndex < layers.count - 1 else { return }
        layers.swapAt(activeLayerIndex, activeLayerIndex + 1)
        activeLayerIndex += 1
    }

    public mutating func moveLayerDown() {
        guard activeLayerIndex > 0 else { return }
        layers.swapAt(activeLayerIndex, activeLayerIndex - 1)
        activeLayerIndex -= 1
    }

    public mutating func mergeLayerDown() {
        commitFloatingSelection()
        guard activeLayerIndex > 0 else { return }
        let source = activeLayer.buffer
        layers[activeLayerIndex - 1].buffer.blend(buffer: source, atX: 0, y: 0)
        layers.remove(at: activeLayerIndex)
        activeLayerIndex -= 1
    }

    public mutating func toggleLayerVisibility(index: Int) {
        guard layers.indices.contains(index) else { return }
        layers[index].visible.toggle()
    }

    public mutating func renameActiveLayer(_ name: String) {
        activeLayer.name = name.isEmpty ? "Layer \(activeLayerIndex + 1)" : name
    }

    private var canvasBounds: CanvasRect {
        CanvasRect(x: 0, y: 0, width: width, height: height)
    }

    private mutating func transformLayers(_ transform: (PixelBuffer) -> PixelBuffer) {
        commitFloatingSelection()
        let transformed = layers.map { transform($0.buffer) }
        width = transformed.first?.width ?? width
        height = transformed.first?.height ?? height
        for i in layers.indices {
            layers[i].buffer = transformed[i]
        }
    }

    private mutating func transformSelectionOrLayers(_ transform: (PixelBuffer) -> PixelBuffer) {
        guard let selection else {
            transformLayers(transform)
            return
        }

        let source: PixelBuffer
        if let floating = selection.floatingBuffer {
            source = floating
        } else {
            source = maskedSelectionImage(from: activeLayer.buffer, selection: selection)
            activeLayer.buffer.clear(rect: selection.bounds, mask: selection.mask)
        }

        let transformed = transform(source)
        self.selection = SelectionModel(
            mask: SelectionMask(bounds: CanvasRect(
                x: selection.bounds.x,
                y: selection.bounds.y,
                width: transformed.width,
                height: transformed.height
            )),
            floatingBuffer: transformed,
            transparentSelection: selection.transparentSelection,
            transparentColor: selection.transparentColor
        )
    }

    private func maskedSelectionImage(from source: PixelBuffer, selection: SelectionModel) -> PixelBuffer {
        var output = source.cropped(to: selection.bounds)
        guard let alpha = selection.mask.alpha else { return output }
        for y in 0..<output.height {
            for x in 0..<output.width {
                let index = y * output.width + x
                guard index < alpha.count, alpha[index] == 0 else { continue }
                output.setColor(.clear, x: x, y: y)
            }
        }
        return output
    }
}

extension PixelBuffer {
    mutating func applyOpacity(_ opacity: Double) {
        let factor = max(0, min(1, opacity))
        for idx in stride(from: 3, to: pixels.count, by: 4) {
            pixels[idx] = UInt8((Double(pixels[idx]) * factor).rounded())
        }
    }

    mutating func makeColorTransparent(_ color: RGBAColor) {
        for y in 0..<height {
            for x in 0..<width where colorAt(x: x, y: y).distance(to: color) < 1 {
                setColor(.clear, x: x, y: y)
            }
        }
    }
}

extension Array {
    fileprivate subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
