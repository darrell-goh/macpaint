import AppKit
import XCTest
@testable import PaintCore

final class PaintCoreTests: XCTestCase {
    private final class FlippedRendererView: NSView {
        var buffer: PixelBuffer

        init(buffer: PixelBuffer, frame: CGRect) {
            self.buffer = buffer
            super.init(frame: frame)
        }

        required init?(coder: NSCoder) {
            nil
        }

        override var isFlipped: Bool { true }

        override func draw(_ dirtyRect: NSRect) {
            CanvasDisplayRenderer.draw(buffer, in: bounds, zoom: 16)
        }
    }

    func testFloodFillRespectsBoundaryAndTopLeftCoordinates() {
        var model = CanvasModel(width: 10, height: 10)
        model.settings.primaryColor = .black
        model.settings.strokeWidth = 1
        model.drawShape(tool: .rectangle, from: CGPoint(x: 1, y: 1), to: CGPoint(x: 8, y: 8))
        model.settings.primaryColor = RGBAColor(r: 255, g: 0, b: 0)
        model.fill(at: CanvasPoint(x: 2, y: 2))

        XCTAssertEqual(model.activeLayer.buffer.colorAt(x: 2, y: 2).r, 255)
        XCTAssertEqual(model.activeLayer.buffer.colorAt(x: 0, y: 0).a, 0)
    }

    func testPencilWritesAtCanvasCoordinateNotMirrored() {
        var model = CanvasModel(width: 6, height: 6)
        model.settings.primaryColor = RGBAColor(r: 0, g: 0, b: 255)
        model.settings.strokeWidth = 1
        model.drawLine(from: CGPoint(x: 1, y: 1), to: CGPoint(x: 4, y: 1))

        XCTAssertGreaterThan(model.activeLayer.buffer.colorAt(x: 2, y: 1).b, 0)
        XCTAssertEqual(model.activeLayer.buffer.colorAt(x: 2, y: 4).b, 0)
    }

    @MainActor
    func testDisplayRendererKeepsTopLeftOrientationInFlippedContext() throws {
        var buffer = PixelBuffer(width: 3, height: 3, fill: .clear)
        buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 0)
        buffer.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 1, y: 2)

        let view = FlippedRendererView(buffer: buffer, frame: CGRect(x: 0, y: 0, width: 48, height: 48))
        let rendered = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: rendered)
        let sampleX = rendered.pixelsWide / 2
        let top = try XCTUnwrap(rendered.colorAt(x: sampleX, y: rendered.pixelsHigh / 6))
        let bottom = try XCTUnwrap(rendered.colorAt(x: sampleX, y: rendered.pixelsHigh * 5 / 6))
        XCTAssertGreaterThan(top.redComponent, 0.8)
        XCTAssertLessThan(top.blueComponent, 0.2)
        XCTAssertGreaterThan(bottom.blueComponent, 0.8)
        XCTAssertLessThan(bottom.redComponent, 0.2)
    }

    func testPNGImageImportKeepsTopLeftOrientation() throws {
        var source = PixelBuffer(width: 3, height: 3, fill: .clear)
        source.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 0)
        source.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 1, y: 2)

        let data = try XCTUnwrap(source.pngData())
        let image = try XCTUnwrap(NSImage(data: data))
        let buffer = try XCTUnwrap(PixelBuffer.from(nsImage: image))

        XCTAssertGreaterThan(buffer.colorAt(x: 1, y: 0).r, 200)
        XCTAssertLessThan(buffer.colorAt(x: 1, y: 0).b, 50)
        XCTAssertGreaterThan(buffer.colorAt(x: 1, y: 2).b, 200)
        XCTAssertLessThan(buffer.colorAt(x: 1, y: 2).r, 50)
    }

    func testPixelBufferNSImageRoundTripKeepsTopLeftOrientation() throws {
        var source = PixelBuffer(width: 3, height: 3, fill: .clear)
        source.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 0)
        source.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 1, y: 2)

        let roundTrip = try XCTUnwrap(PixelBuffer.from(nsImage: source.nsImage()))

        XCTAssertGreaterThan(roundTrip.colorAt(x: 1, y: 0).r, 200)
        XCTAssertLessThan(roundTrip.colorAt(x: 1, y: 0).b, 50)
        XCTAssertGreaterThan(roundTrip.colorAt(x: 1, y: 2).b, 200)
        XCTAssertLessThan(roundTrip.colorAt(x: 1, y: 2).r, 50)
    }

    func testFillToleranceCanCrossSimilarColors() {
        var buffer = PixelBuffer(width: 3, height: 1, fill: .clear)
        buffer.setColor(RGBAColor(r: 100, g: 100, b: 100), x: 0, y: 0)
        buffer.setColor(RGBAColor(r: 103, g: 100, b: 100), x: 1, y: 0)
        buffer.setColor(RGBAColor(r: 180, g: 100, b: 100), x: 2, y: 0)
        buffer.floodFill(startX: 0, startY: 0, replacement: RGBAColor(r: 0, g: 0, b: 255), tolerancePercent: 2)

        XCTAssertEqual(buffer.colorAt(x: 0, y: 0).b, 255)
        XCTAssertEqual(buffer.colorAt(x: 1, y: 0).b, 255)
        XCTAssertEqual(buffer.colorAt(x: 2, y: 0).r, 180)
    }

    func testCropToSelectionResizesCanvasAndKeepsSelectedPixels() {
        var model = CanvasModel(width: 4, height: 3)
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 1)
        model.layers[0].buffer.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 2, y: 1)
        model.select(rect: CanvasRect(x: 1, y: 1, width: 2, height: 1))

        model.cropToSelection()

        XCTAssertEqual(model.width, 2)
        XCTAssertEqual(model.height, 1)
        XCTAssertNil(model.selection)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 0, y: 0).r, 255)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 1, y: 0).b, 255)
    }

    func testRotateRightMapsPixels() {
        var buffer = PixelBuffer(width: 2, height: 3, fill: .clear)
        buffer.setColor(.black, x: 0, y: 0)
        buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 2)

        let rotated = buffer.rotatedRight()

        XCTAssertEqual(rotated.width, 3)
        XCTAssertEqual(rotated.height, 2)
        XCTAssertEqual(rotated.colorAt(x: 2, y: 0), .black)
        XCTAssertEqual(rotated.colorAt(x: 0, y: 1).r, 255)
    }

    func testRotateSelectionCreatesFloatingSelectionWithoutResizingCanvas() {
        var model = CanvasModel(width: 4, height: 3)
        model.layers[0].buffer.setColor(.black, x: 1, y: 0)
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 2, y: 1)
        model.select(rect: CanvasRect(x: 1, y: 0, width: 2, height: 2))

        model.rotateRight()

        XCTAssertEqual(model.width, 4)
        XCTAssertEqual(model.height, 3)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 1, y: 0), .clear)
        XCTAssertEqual(model.selection?.bounds, CanvasRect(x: 1, y: 0, width: 2, height: 2))
        XCTAssertEqual(model.selection?.floatingBuffer?.colorAt(x: 1, y: 0), .black)
        XCTAssertEqual(model.selection?.floatingBuffer?.colorAt(x: 0, y: 1).r, 255)
    }

    func testFlipHorizontalAndVerticalMapPixels() {
        var buffer = PixelBuffer(width: 3, height: 2, fill: .clear)
        buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 0, y: 0)
        buffer.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 2, y: 1)

        let horizontal = buffer.flippedHorizontal()
        let vertical = buffer.flippedVertical()

        XCTAssertEqual(horizontal.colorAt(x: 2, y: 0).r, 255)
        XCTAssertEqual(horizontal.colorAt(x: 0, y: 1).b, 255)
        XCTAssertEqual(vertical.colorAt(x: 0, y: 1).r, 255)
        XCTAssertEqual(vertical.colorAt(x: 2, y: 0).b, 255)
    }

    func testResizeImageAndCanvasUseTopLeftOrigin() {
        var model = CanvasModel(width: 2, height: 2)
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 0, y: 0)

        model.resizeImage(width: 4, height: 4)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 0, y: 0).r, 255)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 3, y: 3).a, 0)

        model.resizeCanvas(width: 6, height: 5)
        XCTAssertEqual(model.width, 6)
        XCTAssertEqual(model.height, 5)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 0, y: 0).r, 255)
        XCTAssertEqual(model.layers[0].buffer.colorAt(x: 5, y: 4).a, 0)
    }

    func testLayerCompositingPreservesAlphaOverBackground() {
        var model = CanvasModel(width: 1, height: 1, backgroundColor: .white)
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0, a: 128), x: 0, y: 0)

        let color = model.composite().colorAt(x: 0, y: 0)

        XCTAssertGreaterThan(color.r, 250)
        XCTAssertGreaterThan(color.g, 120)
        XCTAssertGreaterThan(color.b, 120)
        XCTAssertEqual(color.a, 255)
    }

    func testBrushKindsProduceDistinctPixelResults() {
        var plain = CanvasModel(width: 30, height: 12)
        plain.settings.tool = .brush
        plain.settings.brushKind = .brush
        plain.settings.primaryColor = .black
        plain.settings.strokeWidth = 3
        plain.drawLine(from: CGPoint(x: 2, y: 6), to: CGPoint(x: 27, y: 6))

        var marker = CanvasModel(width: 30, height: 12)
        marker.settings.tool = .brush
        marker.settings.brushKind = .marker
        marker.settings.primaryColor = .black
        marker.settings.strokeWidth = 3
        marker.drawLine(from: CGPoint(x: 2, y: 6), to: CGPoint(x: 27, y: 6))

        var airbrush = CanvasModel(width: 30, height: 12)
        airbrush.settings.tool = .brush
        airbrush.settings.brushKind = .airbrush
        airbrush.settings.primaryColor = .black
        airbrush.settings.strokeWidth = 3
        airbrush.drawLine(from: CGPoint(x: 2, y: 6), to: CGPoint(x: 27, y: 6))

        XCTAssertNotEqual(plain.layers[0].buffer.pixels, marker.layers[0].buffer.pixels)
        XCTAssertNotEqual(plain.layers[0].buffer.pixels, airbrush.layers[0].buffer.pixels)
    }

    func testTransparentFloatingSelectionCompositesWithoutBackgroundColor() {
        var model = CanvasModel(width: 2, height: 1)
        model.backgroundVisible = false
        model.layers[0].buffer.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 0, y: 0)
        model.settings.transparentSelection = true
        model.settings.secondaryColor = .white
        var pasted = PixelBuffer(width: 2, height: 1, fill: .clear)
        pasted.setColor(.white, x: 0, y: 0)
        pasted.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 0)

        model.paste(pasted, at: CanvasPoint(x: 0, y: 0))
        let composite = model.composite()

        XCTAssertEqual(composite.colorAt(x: 0, y: 0).b, 255)
        XCTAssertEqual(composite.colorAt(x: 1, y: 0).r, 255)
    }

    func testSelectionCopyAppliesFreeformMaskAlpha() {
        var model = CanvasModel(width: 2, height: 2)
        model.layers[0].buffer.fillAll(.black)
        model.selection = SelectionModel(
            mask: SelectionMask(bounds: CanvasRect(x: 0, y: 0, width: 2, height: 2), alpha: [255, 0, 0, 255])
        )

        let image = model.activeLayerSelectionImage()

        XCTAssertEqual(image.colorAt(x: 0, y: 0), .black)
        XCTAssertEqual(image.colorAt(x: 1, y: 0), .clear)
        XCTAssertEqual(image.colorAt(x: 0, y: 1), .clear)
        XCTAssertEqual(image.colorAt(x: 1, y: 1), .black)
    }

    func testLayerRenameFallsBackForBlankName() {
        var model = CanvasModel(width: 1, height: 1)
        model.renameActiveLayer("Ink")
        XCTAssertEqual(model.activeLayer.name, "Ink")

        model.renameActiveLayer("")
        XCTAssertEqual(model.activeLayer.name, "Layer 1")
    }

    func testTextAttributesCarryAlignmentAndUnderline() throws {
        var settings = ToolSettings()
        settings.textAlignment = .center
        settings.underline = true

        let attributes = settings.textAttributes()
        let paragraph = try XCTUnwrap(attributes[.paragraphStyle] as? NSParagraphStyle)

        XCTAssertEqual(paragraph.alignment, .center)
        XCTAssertEqual(attributes[.underlineStyle] as? Int, NSUnderlineStyle.single.rawValue)
    }

    func testImageExportWritesSupportedFormats() throws {
        var model = CanvasModel(width: 2, height: 2)
        model.backgroundVisible = false
        model.layers[0].buffer.setColor(RGBAColor(r: 0, g: 255, b: 0, a: 128), x: 0, y: 0)
        let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        for fileExtension in ["png", "jpg", "bmp", "gif", "tiff"] {
            let url = directory.appendingPathComponent("export.\(fileExtension)")
            try ImageCodec.export(model: model, to: url)
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let size = try XCTUnwrap(attributes[.size] as? NSNumber)
            XCTAssertGreaterThan(size.intValue, 0, fileExtension)
        }
    }

    func testPNGExportPreservesAlphaAndJPEGFlattens() throws {
        var model = CanvasModel(width: 1, height: 1)
        model.backgroundVisible = false
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0, a: 100), x: 0, y: 0)
        let directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let pngURL = directory.appendingPathComponent("alpha.png")
        let jpgURL = directory.appendingPathComponent("flat.jpg")
        try ImageCodec.export(model: model, to: pngURL)
        try ImageCodec.export(model: model, to: jpgURL)

        let pngModel = try ImageCodec.modelFromImage(at: pngURL)
        let jpgModel = try ImageCodec.modelFromImage(at: jpgURL)

        XCTAssertLessThan(pngModel.layers[0].buffer.colorAt(x: 0, y: 0).a, 255)
        XCTAssertEqual(jpgModel.layers[0].buffer.colorAt(x: 0, y: 0).a, 255)
    }

    func testProjectRoundTripKeepsLayersAndBackground() throws {
        var model = CanvasModel(width: 4, height: 3)
        model.backgroundColor = RGBAColor(r: 10, g: 20, b: 30)
        model.layers[0].name = "Base"
        model.layers[0].buffer.setColor(.black, x: 1, y: 1)
        model.addLayer(name: "Top")
        model.layers[1].visible = false

        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString).appendingPathExtension("paintproj")
        try ProjectFile.save(model, to: url)
        let loaded = try ProjectFile.load(from: url)
        try? FileManager.default.removeItem(at: url)

        XCTAssertEqual(loaded.width, 4)
        XCTAssertEqual(loaded.height, 3)
        XCTAssertEqual(loaded.backgroundColor, RGBAColor(r: 10, g: 20, b: 30))
        XCTAssertEqual(loaded.layers.count, 2)
        XCTAssertEqual(loaded.layers[0].name, "Base")
        XCTAssertFalse(loaded.layers[1].visible)
        XCTAssertEqual(loaded.layers[0].buffer.colorAt(x: 1, y: 1), .black)
    }

    func testUndoRedoRestoresSnapshots() {
        var doc = PaintDocument(model: CanvasModel(width: 2, height: 2))
        doc.perform {
            $0.layers[0].buffer.setColor(.black, x: 1, y: 1)
        }
        XCTAssertEqual(doc.model.layers[0].buffer.colorAt(x: 1, y: 1), .black)

        doc.undo()
        XCTAssertEqual(doc.model.layers[0].buffer.colorAt(x: 1, y: 1), .clear)

        doc.redo()
        XCTAssertEqual(doc.model.layers[0].buffer.colorAt(x: 1, y: 1), .black)
    }

    func testDocumentModifiedStateClearsOnlyAfterSaveMarker() {
        var doc = PaintDocument(model: CanvasModel(width: 2, height: 2))
        XCTAssertFalse(doc.isModified)

        doc.perform {
            $0.layers[0].buffer.setColor(.black, x: 0, y: 0)
        }
        XCTAssertTrue(doc.isModified)

        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("close-warning.paintproj")
        doc.markSaved(at: url)

        XCTAssertFalse(doc.isModified)
        XCTAssertEqual(doc.fileURL, url)
    }
}
