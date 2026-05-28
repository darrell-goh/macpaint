import AppKit
import XCTest
@testable import PaintCore

final class PaintCoreTests: XCTestCase {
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

    func testDisplayRendererKeepsTopLeftOrientationInFlippedContext() throws {
        var buffer = PixelBuffer(width: 3, height: 3, fill: .clear)
        buffer.setColor(RGBAColor(r: 255, g: 0, b: 0), x: 1, y: 0)
        buffer.setColor(RGBAColor(r: 0, g: 0, b: 255), x: 1, y: 2)

        let image = NSImage(size: CGSize(width: 3, height: 3))
        image.lockFocusFlipped(true)
        CanvasDisplayRenderer.draw(buffer, in: CGRect(x: 0, y: 0, width: 3, height: 3), zoom: 1)
        image.unlockFocus()

        let data = try XCTUnwrap(image.tiffRepresentation)
        let rendered = try XCTUnwrap(NSBitmapImageRep(data: data))
        let top = try XCTUnwrap(rendered.colorAt(x: 1, y: 0))
        let bottom = try XCTUnwrap(rendered.colorAt(x: 1, y: 2))
        XCTAssertGreaterThan(top.redComponent, 0.8)
        XCTAssertLessThan(top.blueComponent, 0.2)
        XCTAssertGreaterThan(bottom.blueComponent, 0.8)
        XCTAssertLessThan(bottom.redComponent, 0.2)
    }

    func testNSImageImportKeepsTopLeftOrientation() throws {
        let image = NSImage(size: CGSize(width: 3, height: 3))
        image.lockFocusFlipped(true)
        NSColor.red.setFill()
        CGRect(x: 0, y: 0, width: 3, height: 1).fill()
        NSColor.blue.setFill()
        CGRect(x: 0, y: 2, width: 3, height: 1).fill()
        image.unlockFocus()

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

    func testLayerCompositingPreservesAlphaOverBackground() {
        var model = CanvasModel(width: 1, height: 1, backgroundColor: .white)
        model.layers[0].buffer.setColor(RGBAColor(r: 255, g: 0, b: 0, a: 128), x: 0, y: 0)

        let color = model.composite().colorAt(x: 0, y: 0)

        XCTAssertGreaterThan(color.r, 250)
        XCTAssertGreaterThan(color.g, 120)
        XCTAssertGreaterThan(color.b, 120)
        XCTAssertEqual(color.a, 255)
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
}
