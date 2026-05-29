import AppKit
import PaintCore

final class PaintCanvasView: NSView {
    var model = CanvasModel() {
        didSet {
            updateFrame()
            needsDisplay = true
        }
    }
    var zoom: CGFloat = 1 {
        didSet {
            zoom = min(max(zoom, 0.1), 32)
            updateFrame()
            needsDisplay = true
        }
    }
    var showGrid = false { didSet { needsDisplay = true } }
    var showRulers = false { didSet { needsDisplay = true } }

    var onOperationStarted: (() -> Void)?
    var onModelChanged: ((CanvasModel) -> Void)?
    var onColorPicked: ((RGBAColor) -> Void)?
    var onTextRequested: ((CanvasRect) -> Void)?
    var onZoomRequested: ((CGFloat) -> Void)?
    var onStatusChanged: ((String) -> Void)?
    var onCutRequested: (() -> Void)?
    var onCopyRequested: (() -> Void)?
    var onPasteRequested: (() -> Void)?
    var onDeleteRequested: (() -> Void)?
    var onCropRequested: (() -> Void)?

    private enum DragMode {
        case none
        case drawing(last: CGPoint)
        case shape(start: CGPoint, current: CGPoint)
        case selecting(start: CGPoint, current: CGPoint, freeform: [CGPoint]?)
        case movingSelection(start: CGPoint, original: CanvasRect)
        case resizingSelection(start: CGPoint, original: CanvasRect, handle: CanvasResizeHandle, floating: PixelBuffer?)
        case resizingCanvas(start: CGPoint, originalWidth: Int, originalHeight: Int, handle: CanvasResizeHandle)
    }

    private struct CanvasResizeHandle: Equatable {
        var horizontal: Int
        var vertical: Int
    }

    private var dragMode: DragMode = .none
    private let handleSize: CGFloat = 8

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        registerForDraggedTypes([.fileURL, .tiff, .png])
        updateFrame()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawBackdrop()
        drawCanvas()
        drawGridIfNeeded()
        drawSelection()
        drawPreview()
        drawCanvasHandles()
        drawRulersIfNeeded()
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: cursorForTool())
        if let selection = model.selection {
            for (rect, handle) in selectionResizeHandles(for: scale(selection.bounds.cgRect)) {
                addCursorRect(rect.insetBy(dx: -3, dy: -3), cursor: cursor(for: handle))
            }
        }
        for (rect, handle) in canvasResizeHandles(for: canvasRect) {
            addCursorRect(rect.insetBy(dx: -3, dy: -3), cursor: cursor(for: handle))
        }
    }

    override func cursorUpdate(with event: NSEvent) {
        cursor(forWindowPoint: event.locationInWindow).set()
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let point = canvasPoint(event)
        let tool = model.settings.tool

        if let selection = model.selection,
           let handle = selectionResizeHandle(atWindowPoint: event.locationInWindow) {
            onOperationStarted?()
            dragMode = .resizingSelection(start: point, original: selection.bounds, handle: handle, floating: selection.floatingBuffer)
            return
        }

        if let handle = canvasResizeHandle(atWindowPoint: event.locationInWindow) {
            onOperationStarted?()
            dragMode = .resizingCanvas(start: point, originalWidth: model.width, originalHeight: model.height, handle: handle)
            return
        }

        if let selection = model.selection, selection.bounds.cgRect.contains(point) {
            onOperationStarted?()
            dragMode = .movingSelection(start: point, original: selection.bounds)
            return
        }

        guard point.x >= 0, point.y >= 0, point.x < CGFloat(model.width), point.y < CGFloat(model.height) else {
            return
        }

        switch tool {
        case .fill:
            onOperationStarted?()
            model.fill(at: CanvasPoint(x: Int(point.x), y: Int(point.y)))
            publishModel()
        case .colorPicker:
            onColorPicked?(model.color(at: CanvasPoint(x: Int(point.x), y: Int(point.y))))
        case .magnifier:
            onZoomRequested?(zoom * (event.modifierFlags.contains(.option) ? 0.5 : 2))
        case .text:
            onTextRequested?(CanvasRect(x: Int(point.x), y: Int(point.y), width: 260, height: 90))
        case .selectRect:
            onOperationStarted?()
            dragMode = .selecting(start: point, current: point, freeform: nil)
        case .selectFreeform:
            onOperationStarted?()
            dragMode = .selecting(start: point, current: point, freeform: [point])
        case .pencil, .brush, .eraser:
            onOperationStarted?()
            model.drawLine(from: point, to: point)
            dragMode = .drawing(last: point)
            publishModel()
        case _ where tool.isShape:
            onOperationStarted?()
            dragMode = .shape(start: point, current: point)
        default:
            break
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let rawPoint = canvasPoint(event)
        let point = clampToCanvas(rawPoint)
        switch dragMode {
        case .drawing(let last):
            model.drawLine(from: last, to: point)
            dragMode = .drawing(last: point)
            publishModel()
        case .shape(let start, _):
            dragMode = .shape(start: start, current: point)
            needsDisplay = true
        case .selecting(let start, _, let freeform):
            if var points = freeform {
                points.append(point)
                dragMode = .selecting(start: start, current: point, freeform: points)
            } else {
                dragMode = .selecting(start: start, current: point, freeform: nil)
            }
            needsDisplay = true
        case .movingSelection(let start, let original):
            var next = original
            next.x += Int((point.x - start.x).rounded())
            next.y += Int((point.y - start.y).rounded())
            next.x = min(max(next.x, -next.width + 1), model.width - 1)
            next.y = min(max(next.y, -next.height + 1), model.height - 1)
            model.selection?.bounds = next
            publishModel()
        case .resizingSelection(let start, let original, let handle, let floating):
            let dx = Int((rawPoint.x - start.x).rounded())
            let dy = Int((rawPoint.y - start.y).rounded())
            let next = resizedSelectionRect(original: original, dx: dx, dy: dy, handle: handle)
            if floating != nil {
                model.selection?.mask = SelectionMask(bounds: next)
                model.selection?.floatingBuffer = floating?.resized(to: next.width, height: next.height)
            } else if model.selection?.mask.alpha != nil {
                model.selection?.mask = SelectionMask(bounds: next)
            } else {
                model.selection?.bounds = next
            }
            publishModel()
        case .resizingCanvas(let start, let originalWidth, let originalHeight, let handle):
            let dx = Int((rawPoint.x - start.x).rounded())
            let dy = Int((rawPoint.y - start.y).rounded())
            let nextWidth: Int
            if handle.horizontal > 0 {
                nextWidth = originalWidth + dx
            } else if handle.horizontal < 0 {
                nextWidth = originalWidth - dx
            } else {
                nextWidth = originalWidth
            }
            let nextHeight: Int
            if handle.vertical > 0 {
                nextHeight = originalHeight + dy
            } else if handle.vertical < 0 {
                nextHeight = originalHeight - dy
            } else {
                nextHeight = originalHeight
            }
            model.resizeCanvas(width: nextWidth, height: nextHeight)
            publishModel()
        case .none:
            break
        }
        updateStatus(point: point)
    }

    override func mouseUp(with event: NSEvent) {
        let point = clampToCanvas(canvasPoint(event))
        switch dragMode {
        case .shape(let start, _):
            model.drawShape(tool: model.settings.tool, from: start, to: point)
            publishModel()
        case .selecting(let start, _, let freeform):
            if let freeform {
                model.select(mask: freeformMask(from: freeform + [point]))
            } else {
                model.select(rect: CanvasRect.normalized(from: start, to: point))
            }
            publishModel()
        case .drawing, .movingSelection, .resizingSelection, .resizingCanvas, .none:
            break
        }
        dragMode = .none
        needsDisplay = true
        updateStatus(point: point)
    }

    override func mouseMoved(with event: NSEvent) {
        cursor(forWindowPoint: event.locationInWindow).set()
        updateStatus(point: canvasPoint(event))
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 51 {
            onOperationStarted?()
            model.deleteSelection()
            publishModel()
            return
        }
        let delta: (Int, Int)?
        switch event.keyCode {
        case 123: delta = (-1, 0)
        case 124: delta = (1, 0)
        case 125: delta = (0, 1)
        case 126: delta = (0, -1)
        default: delta = nil
        }
        if let delta, model.selection != nil {
            onOperationStarted?()
            model.selection?.bounds.x += delta.0
            model.selection?.bounds.y += delta.1
            publishModel()
            return
        }
        super.keyDown(with: event)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let url = NSURL(from: sender.draggingPasteboard) as URL?,
              let imported = try? ImageCodec.modelFromImage(at: url) else { return false }
        onOperationStarted?()
        model.paste(imported.layers[0].buffer, at: CanvasPoint(x: 20, y: 20))
        publishModel()
        return true
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(contextMenuItem("Cut", #selector(contextCut)))
        menu.addItem(contextMenuItem("Copy", #selector(contextCopy)))
        menu.addItem(contextMenuItem("Paste", #selector(contextPaste)))
        menu.addItem(.separator())
        menu.addItem(contextMenuItem("Delete Selection", #selector(contextDelete)))
        menu.addItem(contextMenuItem("Crop", #selector(contextCrop)))
        return menu
    }

    func setZoom(_ zoom: CGFloat) {
        self.zoom = zoom
    }

    private func drawBackdrop() {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        drawCheckerboard(in: canvasRect)
    }

    private func drawCanvas() {
        CanvasDisplayRenderer.draw(model.composite(), in: canvasRect, zoom: zoom)
        NSColor.gray.setStroke()
        NSBezierPath(rect: canvasRect).stroke()
    }

    private func drawCheckerboard(in rect: CGRect) {
        let size: CGFloat = max(8, 8 * zoom)
        let light = NSColor(calibratedWhite: 0.88, alpha: 1)
        let dark = NSColor(calibratedWhite: 0.72, alpha: 1)
        var y = rect.minY
        var row = 0
        while y < rect.maxY {
            var x = rect.minX
            var col = 0
            while x < rect.maxX {
                ((row + col).isMultiple(of: 2) ? light : dark).setFill()
                CGRect(x: x, y: y, width: min(size, rect.maxX - x), height: min(size, rect.maxY - y)).fill()
                x += size
                col += 1
            }
            y += size
            row += 1
        }
    }

    private func drawGridIfNeeded() {
        guard showGrid, zoom >= 4, let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setStrokeColor(NSColor(calibratedWhite: 0.65, alpha: 0.55).cgColor)
        context.setLineWidth(1)
        for x in 0...model.width {
            let px = CGFloat(x) * zoom + 0.5
            context.move(to: CGPoint(x: px, y: 0))
            context.addLine(to: CGPoint(x: px, y: CGFloat(model.height) * zoom))
        }
        for y in 0...model.height {
            let py = CGFloat(y) * zoom + 0.5
            context.move(to: CGPoint(x: 0, y: py))
            context.addLine(to: CGPoint(x: CGFloat(model.width) * zoom, y: py))
        }
        context.strokePath()
        context.restoreGState()
    }

    private func drawSelection() {
        guard let selection = model.selection else { return }
        let rect = scale(selection.bounds.cgRect)
        NSColor.selectedControlColor.setStroke()
        let path = NSBezierPath(rect: rect)
        path.lineWidth = 1
        path.setLineDash([4, 3], count: 2, phase: 0)
        path.stroke()
        for handle in handles(for: rect) {
            NSColor.white.setFill()
            handle.fill()
            NSColor.black.setStroke()
            NSBezierPath(rect: handle).stroke()
        }
    }

    private func drawPreview() {
        switch dragMode {
        case let .shape(start, current):
            drawShapePreview(start: start, current: current)
        case let .selecting(start, current, freeform):
            drawSelectionPreview(start: start, current: current, freeform: freeform)
        default:
            break
        }
    }

    private func drawShapePreview(start: CGPoint, current: CGPoint) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let rect = CanvasRect.normalized(from: start, to: current)
        context.saveGState()
        context.scaleBy(x: zoom, y: zoom)
        context.setStrokeColor(NSColor.systemBlue.cgColor)
        context.setLineWidth(max(1, CGFloat(model.settings.strokeWidth)))
        context.addPath(ShapeFactory.path(for: model.settings.tool, in: rect))
        context.strokePath()
        context.restoreGState()
    }

    private func drawSelectionPreview(start: CGPoint, current: CGPoint, freeform: [CGPoint]?) {
        NSColor.selectedControlColor.setStroke()
        let path = NSBezierPath()
        path.lineWidth = 1
        path.setLineDash([4, 3], count: 2, phase: 0)
        if let freeform, let first = freeform.first {
            path.move(to: scaledPoint(first))
            for point in freeform.dropFirst() {
                path.line(to: scaledPoint(point))
            }
            path.line(to: scaledPoint(current))
        } else {
            path.appendRect(scale(CanvasRect.normalized(from: start, to: current).cgRect))
        }
        path.stroke()
    }

    private func drawCanvasHandles() {
        NSColor.controlAccentColor.setFill()
        for (rect, _) in canvasResizeHandles(for: canvasRect) {
            rect.fill()
        }
    }

    private func drawRulersIfNeeded() {
        guard showRulers else { return }
        NSColor(calibratedWhite: 0.96, alpha: 1).setFill()
        CGRect(x: 0, y: 0, width: bounds.width, height: 20).fill()
        CGRect(x: 0, y: 0, width: 36, height: bounds.height).fill()
        NSColor.secondaryLabelColor.setStroke()
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 9), .foregroundColor: NSColor.secondaryLabelColor]
        for x in stride(from: 0, through: model.width, by: max(1, Int(50 / max(zoom, 1)))) {
            let px = CGFloat(x) * zoom
            NSBezierPath.strokeLine(from: CGPoint(x: px, y: 0), to: CGPoint(x: px, y: 20))
            "\(x)".draw(at: CGPoint(x: px + 2, y: 4), withAttributes: attrs)
        }
        for y in stride(from: 0, through: model.height, by: max(1, Int(50 / max(zoom, 1)))) {
            let py = CGFloat(y) * zoom
            NSBezierPath.strokeLine(from: CGPoint(x: 0, y: py), to: CGPoint(x: 36, y: py))
            "\(y)".draw(at: CGPoint(x: 2, y: py + 2), withAttributes: attrs)
        }
    }

    private func publishModel() {
        onModelChanged?(model)
        needsDisplay = true
    }

    @objc private func contextCut() { onCutRequested?() }
    @objc private func contextCopy() { onCopyRequested?() }
    @objc private func contextPaste() { onPasteRequested?() }
    @objc private func contextDelete() { onDeleteRequested?() }
    @objc private func contextCrop() { onCropRequested?() }

    private func contextMenuItem(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func updateFrame() {
        frame.size = CGSize(width: CGFloat(model.width) * zoom, height: CGFloat(model.height) * zoom)
        superview?.needsLayout = true
        window?.invalidateCursorRects(for: self)
    }

    private var canvasRect: CGRect {
        CGRect(x: 0, y: 0, width: CGFloat(model.width) * zoom, height: CGFloat(model.height) * zoom)
    }

    private func scale(_ rect: CGRect) -> CGRect {
        CGRect(x: rect.minX * zoom, y: rect.minY * zoom, width: rect.width * zoom, height: rect.height * zoom)
    }

    private func scaledPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * zoom, y: point.y * zoom)
    }

    private func canvasPoint(_ event: NSEvent) -> CGPoint {
        let viewPoint = convert(event.locationInWindow, from: nil)
        return CGPoint(x: viewPoint.x / zoom, y: viewPoint.y / zoom)
    }

    private func clampToCanvas(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(max(point.x, 0), CGFloat(model.width)), y: min(max(point.y, 0), CGFloat(model.height)))
    }

    private func updateStatus(point: CGPoint) {
        let selection = model.selection.map { " sel \($0.bounds.width)x\($0.bounds.height)" } ?? ""
        onStatusChanged?("\(model.width)x\(model.height)  x:\(Int(point.x)) y:\(Int(point.y))  \(Int(zoom * 100))%\(selection)")
    }

    private func handles(for rect: CGRect) -> [CGRect] {
        let s = handleSize
        return [
            CGRect(x: rect.minX, y: rect.minY, width: s, height: s),
            CGRect(x: rect.midX - s / 2, y: rect.minY, width: s, height: s),
            CGRect(x: rect.maxX - s, y: rect.minY, width: s, height: s),
            CGRect(x: rect.minX, y: rect.midY - s / 2, width: s, height: s),
            CGRect(x: rect.maxX - s, y: rect.midY - s / 2, width: s, height: s),
            CGRect(x: rect.minX, y: rect.maxY - s, width: s, height: s),
            CGRect(x: rect.midX - s / 2, y: rect.maxY - s, width: s, height: s),
            CGRect(x: rect.maxX - s, y: rect.maxY - s, width: s, height: s)
        ]
    }

    private func canvasResizeHandles(for rect: CGRect) -> [(CGRect, CanvasResizeHandle)] {
        let rects = handles(for: rect)
        let handles = [
            CanvasResizeHandle(horizontal: -1, vertical: -1),
            CanvasResizeHandle(horizontal: 0, vertical: -1),
            CanvasResizeHandle(horizontal: 1, vertical: -1),
            CanvasResizeHandle(horizontal: -1, vertical: 0),
            CanvasResizeHandle(horizontal: 1, vertical: 0),
            CanvasResizeHandle(horizontal: -1, vertical: 1),
            CanvasResizeHandle(horizontal: 0, vertical: 1),
            CanvasResizeHandle(horizontal: 1, vertical: 1)
        ]
        return Array(zip(rects, handles))
    }

    private func canvasResizeHandle(atWindowPoint windowPoint: CGPoint) -> CanvasResizeHandle? {
        let point = convert(windowPoint, from: nil)
        return canvasResizeHandles(for: canvasRect)
            .first { $0.0.insetBy(dx: -3, dy: -3).contains(point) }?
            .1
    }

    private func selectionResizeHandles(for rect: CGRect) -> [(CGRect, CanvasResizeHandle)] {
        canvasResizeHandles(for: rect)
    }

    private func selectionResizeHandle(atWindowPoint windowPoint: CGPoint) -> CanvasResizeHandle? {
        guard let selection = model.selection else { return nil }
        let point = convert(windowPoint, from: nil)
        return selectionResizeHandles(for: scale(selection.bounds.cgRect))
            .first { $0.0.insetBy(dx: -3, dy: -3).contains(point) }?
            .1
    }

    private func cursor(forWindowPoint windowPoint: CGPoint) -> NSCursor {
        if let handle = selectionResizeHandle(atWindowPoint: windowPoint) {
            return cursor(for: handle)
        }
        if let handle = canvasResizeHandle(atWindowPoint: windowPoint) {
            return cursor(for: handle)
        }
        return cursorForTool()
    }

    private func cursor(for handle: CanvasResizeHandle) -> NSCursor {
        if handle.horizontal == 0 {
            return .resizeUpDown
        }
        if handle.vertical == 0 {
            return .resizeLeftRight
        }
        return .crosshair
    }

    private func cursorForTool() -> NSCursor {
        switch model.settings.tool {
        case .text:
            return .iBeam
        case .fill, .colorPicker:
            return .pointingHand
        case .magnifier:
            return .openHand
        case .selectRect, .selectFreeform:
            return .crosshair
        default:
            return .crosshair
        }
    }

    private func resizedSelectionRect(original: CanvasRect, dx: Int, dy: Int, handle: CanvasResizeHandle) -> CanvasRect {
        var x = original.x
        var y = original.y
        var maxX = original.maxX
        var maxY = original.maxY

        if handle.horizontal < 0 {
            x = min(max(original.x + dx, 0), original.maxX - 1)
        } else if handle.horizontal > 0 {
            maxX = min(max(original.maxX + dx, original.x + 1), model.width)
        }

        if handle.vertical < 0 {
            y = min(max(original.y + dy, 0), original.maxY - 1)
        } else if handle.vertical > 0 {
            maxY = min(max(original.maxY + dy, original.y + 1), model.height)
        }

        return CanvasRect(x: x, y: y, width: max(1, maxX - x), height: max(1, maxY - y))
    }

    private func freeformMask(from points: [CGPoint]) -> SelectionMask {
        let clamped = points.map(clampToCanvas)
        guard clamped.count >= 3 else {
            return SelectionMask(bounds: CanvasRect.normalized(from: points.first ?? .zero, to: points.last ?? .zero))
        }
        let minX = max(0, Int(floor(clamped.map(\.x).min() ?? 0)))
        let minY = max(0, Int(floor(clamped.map(\.y).min() ?? 0)))
        let maxX = min(model.width, Int(ceil(clamped.map(\.x).max() ?? 0)))
        let maxY = min(model.height, Int(ceil(clamped.map(\.y).max() ?? 0)))
        let bounds = CanvasRect(x: minX, y: minY, width: max(1, maxX - minX), height: max(1, maxY - minY))
        var alpha = Array(repeating: UInt8(0), count: bounds.width * bounds.height)
        for y in 0..<bounds.height {
            for x in 0..<bounds.width {
                let point = CGPoint(x: CGFloat(bounds.x + x) + 0.5, y: CGFloat(bounds.y + y) + 0.5)
                if pointInPolygon(point, polygon: clamped) {
                    alpha[y * bounds.width + x] = 255
                }
            }
        }
        if !alpha.contains(255) {
            alpha = Array(repeating: 255, count: bounds.width * bounds.height)
        }
        return SelectionMask(bounds: bounds, alpha: alpha)
    }

    private func pointInPolygon(_ point: CGPoint, polygon: [CGPoint]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in polygon.indices {
            let a = polygon[i]
            let b = polygon[j]
            if (a.y > point.y) != (b.y > point.y) {
                let denominator = b.y - a.y
                if abs(denominator) > .ulpOfOne {
                    let crossingX = (b.x - a.x) * (point.y - a.y) / denominator + a.x
                    if point.x < crossingX {
                        inside.toggle()
                    }
                }
            }
            j = i
        }
        return inside
    }
}
