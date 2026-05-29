import AppKit
import PaintCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowController: PaintWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        buildMenu()
        let controller = PaintWindowController()
        controller.showWindow(nil)
        windowController = controller
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        windowController?.confirmCloseIfNeeded() == false ? .terminateCancel : .terminateNow
    }

    private func buildMenu() {
        let main = NSMenu()
        main.addItem(appMenu())
        main.addItem(fileMenu())
        main.addItem(editMenu())
        main.addItem(viewMenu())
        main.addItem(imageMenu())
        main.addItem(toolsMenu())
        main.addItem(layerMenu())
        NSApp.mainMenu = main
    }

    private func appMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu()
        menu.addItem(withTitle: "Quit Paint", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.submenu = menu
        return item
    }

    private func fileMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "File")
        menu.addItem(menuItem("New", #selector(newFile), "n"))
        menu.addItem(menuItem("Open...", #selector(openFile), "o"))
        menu.addItem(.separator())
        menu.addItem(menuItem("Save", #selector(saveFile), "s"))
        menu.addItem(saveAsMenu())
        menu.addItem(exportMenu())
        menu.addItem(.separator())
        menu.addItem(menuItem("Page Setup...", #selector(pageSetup), ""))
        menu.addItem(menuItem("Print...", #selector(printImage), "p"))
        menu.addItem(.separator())
        menu.addItem(menuItem("Image Properties...", #selector(imageProperties), "i"))
        item.submenu = menu
        return item
    }

    private func saveAsMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Save As", action: nil, keyEquivalent: "")
        let menu = NSMenu(title: "Save As")
        menu.addItem(menuItem("PNG Picture...", #selector(saveAsPNG), ""))
        menu.addItem(menuItem("JPEG Picture...", #selector(saveAsJPEG), ""))
        menu.addItem(menuItem("BMP Picture...", #selector(saveAsBMP), ""))
        menu.addItem(menuItem("GIF Picture...", #selector(saveAsGIF), ""))
        menu.addItem(menuItem("TIFF Picture...", #selector(saveAsTIFF), ""))
        menu.addItem(.separator())
        menu.addItem(menuItem("Paint Project...", #selector(saveProjectAs), ""))
        let other = menuItem("Other Formats...", #selector(saveAsFile), "S")
        other.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(other)
        item.submenu = menu
        return item
    }

    private func exportMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Export", action: nil, keyEquivalent: "")
        let menu = NSMenu(title: "Export")
        menu.addItem(menuItem("PNG Picture...", #selector(exportPNG), ""))
        menu.addItem(menuItem("JPEG Picture...", #selector(exportJPEG), ""))
        menu.addItem(menuItem("BMP Picture...", #selector(exportBMP), ""))
        menu.addItem(menuItem("GIF Picture...", #selector(exportGIF), ""))
        menu.addItem(menuItem("TIFF Picture...", #selector(exportTIFF), ""))
        let other = menuItem("Other Formats...", #selector(exportFile), "e")
        menu.addItem(other)
        item.submenu = menu
        return item
    }

    private func editMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Edit")
        menu.addItem(menuItem("Undo", #selector(undo), "z"))
        menu.addItem(menuItem("Redo", #selector(redo), "y"))
        menu.addItem(.separator())
        menu.addItem(menuItem("Cut", #selector(cut), "x"))
        menu.addItem(menuItem("Copy", #selector(copySelection), "c"))
        let copyVisible = menuItem("Copy Visible Layers", #selector(copyVisibleLayers), "C")
        copyVisible.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(copyVisible)
        menu.addItem(menuItem("Paste", #selector(paste), "v"))
        menu.addItem(menuItem("Paste From File...", #selector(pasteFromFile), ""))
        menu.addItem(menuItem("Delete Selection", #selector(deleteSelection), "\u{8}"))
        menu.addItem(menuItem("Select All", #selector(selectAll), "a"))
        menu.addItem(menuItem("Transparent Selection", #selector(toggleTransparentSelection), ""))
        item.submenu = menu
        return item
    }

    private func viewMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "View")
        menu.addItem(menuItem("Zoom In", #selector(zoomIn), "+"))
        menu.addItem(menuItem("Zoom Out", #selector(zoomOut), "-"))
        menu.addItem(menuItem("Actual Size", #selector(actualSize), "0"))
        menu.addItem(menuItem("Fit to Window", #selector(fitToWindow), "9"))
        menu.addItem(.separator())
        menu.addItem(menuItem("Gridlines", #selector(toggleGrid), "g"))
        menu.addItem(menuItem("Rulers", #selector(toggleRulers), "r"))
        menu.addItem(menuItem("Toolbar", #selector(toggleToolbar), ""))
        menu.addItem(menuItem("Status Bar", #selector(toggleStatusBar), ""))
        item.submenu = menu
        return item
    }

    private func imageMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Image")
        menu.addItem(menuItem("Crop", #selector(crop), "k"))
        menu.addItem(menuItem("Resize and Skew...", #selector(resizeAndSkew), "w"))
        menu.addItem(.separator())
        menu.addItem(rotateMenu())
        menu.addItem(flipMenu())
        menu.addItem(.separator())
        menu.addItem(menuItem("Image Properties...", #selector(imageProperties), "i"))
        item.submenu = menu
        return item
    }

    private func rotateMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Rotate", action: nil, keyEquivalent: "")
        let menu = NSMenu(title: "Rotate")
        menu.addItem(menuItem("Rotate Right 90", #selector(rotateRight), "r"))
        menu.addItem(menuItem("Rotate Left 90", #selector(rotateLeft), "l"))
        menu.addItem(menuItem("Rotate 180", #selector(rotate180), ""))
        item.submenu = menu
        return item
    }

    private func flipMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Flip", action: nil, keyEquivalent: "")
        let menu = NSMenu(title: "Flip")
        menu.addItem(menuItem("Flip Horizontal", #selector(flipHorizontal), "h"))
        menu.addItem(menuItem("Flip Vertical", #selector(flipVertical), "j"))
        item.submenu = menu
        return item
    }

    private func toolsMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Tools")
        menu.addItem(menuItem("Select", #selector(selectTool), ""))
        menu.addItem(menuItem("Free-form Select", #selector(selectFreeformTool), ""))
        menu.addItem(.separator())
        menu.addItem(menuItem("Pencil", #selector(pencilTool), ""))
        menu.addItem(menuItem("Brush", #selector(brushTool), ""))
        menu.addItem(menuItem("Eraser", #selector(eraserTool), ""))
        menu.addItem(menuItem("Fill With Color", #selector(fillTool), ""))
        menu.addItem(menuItem("Color Picker", #selector(colorPickerTool), ""))
        menu.addItem(menuItem("Text", #selector(textTool), ""))
        menu.addItem(menuItem("Text Settings...", #selector(textSettings), ""))
        menu.addItem(menuItem("Magnifier", #selector(magnifierTool), ""))
        menu.addItem(.separator())
        menu.addItem(shapesMenu())
        item.submenu = menu
        return item
    }

    private func shapesMenu() -> NSMenuItem {
        let item = NSMenuItem(title: "Shapes", action: nil, keyEquivalent: "")
        let menu = NSMenu(title: "Shapes")
        menu.addItem(menuItem("Line", #selector(lineTool), ""))
        menu.addItem(menuItem("Curve", #selector(curveTool), ""))
        menu.addItem(menuItem("Rectangle", #selector(rectangleTool), ""))
        menu.addItem(menuItem("Rounded Rectangle", #selector(roundedRectangleTool), ""))
        menu.addItem(menuItem("Oval", #selector(ovalTool), ""))
        menu.addItem(menuItem("Polygon", #selector(polygonTool), ""))
        menu.addItem(menuItem("Triangle", #selector(triangleTool), ""))
        menu.addItem(menuItem("Right Triangle", #selector(rightTriangleTool), ""))
        menu.addItem(menuItem("Diamond", #selector(diamondTool), ""))
        menu.addItem(menuItem("Pentagon", #selector(pentagonTool), ""))
        menu.addItem(menuItem("Hexagon", #selector(hexagonTool), ""))
        menu.addItem(menuItem("Left Arrow", #selector(arrowLeftTool), ""))
        menu.addItem(menuItem("Right Arrow", #selector(arrowRightTool), ""))
        menu.addItem(menuItem("Up Arrow", #selector(arrowUpTool), ""))
        menu.addItem(menuItem("Down Arrow", #selector(arrowDownTool), ""))
        menu.addItem(menuItem("4-Point Star", #selector(star4Tool), ""))
        menu.addItem(menuItem("5-Point Star", #selector(star5Tool), ""))
        menu.addItem(menuItem("Callout", #selector(calloutTool), ""))
        menu.addItem(menuItem("Heart", #selector(heartTool), ""))
        menu.addItem(menuItem("Lightning", #selector(lightningTool), ""))
        item.submenu = menu
        return item
    }

    private func layerMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Layers")
        menu.addItem(menuItem("New Layer", #selector(addLayer), ""))
        menu.addItem(menuItem("Duplicate Layer", #selector(duplicateLayer), ""))
        menu.addItem(menuItem("Rename Layer...", #selector(renameLayer), ""))
        menu.addItem(menuItem("Delete Layer", #selector(deleteLayer), ""))
        menu.addItem(menuItem("Merge Down", #selector(mergeLayerDown), ""))
        menu.addItem(.separator())
        menu.addItem(menuItem("Move Layer Up", #selector(moveLayerUp), ""))
        menu.addItem(menuItem("Move Layer Down", #selector(moveLayerDown), ""))
        item.submenu = menu
        return item
    }

    private func menuItem(_ title: String, _ action: Selector, _ key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func newFile() { windowController?.newFile() }
    @objc private func openFile() { windowController?.openFile() }
    @objc private func saveFile() { windowController?.saveFile() }
    @objc private func saveAsFile() { windowController?.saveAsFile() }
    @objc private func saveAsPNG() { windowController?.saveAsPNG() }
    @objc private func saveAsJPEG() { windowController?.saveAsJPEG() }
    @objc private func saveAsBMP() { windowController?.saveAsBMP() }
    @objc private func saveAsGIF() { windowController?.saveAsGIF() }
    @objc private func saveAsTIFF() { windowController?.saveAsTIFF() }
    @objc private func saveProjectAs() { windowController?.saveProjectAs() }
    @objc private func exportFile() { windowController?.exportFile() }
    @objc private func exportPNG() { windowController?.exportPNG() }
    @objc private func exportJPEG() { windowController?.exportJPEG() }
    @objc private func exportBMP() { windowController?.exportBMP() }
    @objc private func exportGIF() { windowController?.exportGIF() }
    @objc private func exportTIFF() { windowController?.exportTIFF() }
    @objc private func pageSetup() { windowController?.pageSetup() }
    @objc private func printImage() { windowController?.printImage() }
    @objc private func undo() { windowController?.undo() }
    @objc private func redo() { windowController?.redo() }
    @objc private func cut() { windowController?.cut() }
    @objc private func copySelection() { windowController?.copySelection() }
    @objc private func copyVisibleLayers() { windowController?.copyVisibleLayers() }
    @objc private func paste() { windowController?.paste() }
    @objc private func pasteFromFile() { windowController?.pasteFromFile() }
    @objc private func deleteSelection() { windowController?.deleteSelection() }
    @objc private func selectAll() { windowController?.selectAllCanvas() }
    @objc private func toggleTransparentSelection() { windowController?.toggleTransparentSelection() }
    @objc private func crop() { windowController?.crop() }
    @objc private func resizeAndSkew() { windowController?.resizeAndSkew() }
    @objc private func imageProperties() { windowController?.imageProperties() }
    @objc private func rotateRight() { windowController?.rotateRight() }
    @objc private func rotateLeft() { windowController?.rotateLeft() }
    @objc private func rotate180() { windowController?.rotate180() }
    @objc private func flipHorizontal() { windowController?.flipHorizontal() }
    @objc private func flipVertical() { windowController?.flipVertical() }
    @objc private func zoomIn() { windowController?.zoomIn() }
    @objc private func zoomOut() { windowController?.zoomOut() }
    @objc private func actualSize() { windowController?.actualSize() }
    @objc private func fitToWindow() { windowController?.fitToWindow() }
    @objc private func toggleGrid() { windowController?.toggleGrid() }
    @objc private func toggleRulers() { windowController?.toggleRulers() }
    @objc private func toggleToolbar() { windowController?.toggleToolbar() }
    @objc private func toggleStatusBar() { windowController?.toggleStatusBar() }
    @objc private func addLayer() { windowController?.addLayer() }
    @objc private func duplicateLayer() { windowController?.duplicateLayer() }
    @objc private func renameLayer() { windowController?.renameLayer() }
    @objc private func deleteLayer() { windowController?.deleteLayer() }
    @objc private func mergeLayerDown() { windowController?.mergeLayerDown() }
    @objc private func moveLayerUp() { windowController?.moveLayerUp() }
    @objc private func moveLayerDown() { windowController?.moveLayerDown() }
    @objc private func selectTool() { windowController?.selectTool(.selectRect) }
    @objc private func selectFreeformTool() { windowController?.selectTool(.selectFreeform) }
    @objc private func pencilTool() { windowController?.selectTool(.pencil) }
    @objc private func brushTool() { windowController?.selectTool(.brush) }
    @objc private func eraserTool() { windowController?.selectTool(.eraser) }
    @objc private func fillTool() { windowController?.selectTool(.fill) }
    @objc private func colorPickerTool() { windowController?.selectTool(.colorPicker) }
    @objc private func textTool() { windowController?.selectTool(.text) }
    @objc private func textSettings() { windowController?.textSettings() }
    @objc private func magnifierTool() { windowController?.selectTool(.magnifier) }
    @objc private func lineTool() { windowController?.selectTool(.line) }
    @objc private func curveTool() { windowController?.selectTool(.curve) }
    @objc private func rectangleTool() { windowController?.selectTool(.rectangle) }
    @objc private func roundedRectangleTool() { windowController?.selectTool(.roundedRectangle) }
    @objc private func ovalTool() { windowController?.selectTool(.oval) }
    @objc private func polygonTool() { windowController?.selectTool(.polygon) }
    @objc private func triangleTool() { windowController?.selectTool(.triangle) }
    @objc private func rightTriangleTool() { windowController?.selectTool(.rightTriangle) }
    @objc private func diamondTool() { windowController?.selectTool(.diamond) }
    @objc private func pentagonTool() { windowController?.selectTool(.pentagon) }
    @objc private func hexagonTool() { windowController?.selectTool(.hexagon) }
    @objc private func arrowLeftTool() { windowController?.selectTool(.arrowLeft) }
    @objc private func arrowRightTool() { windowController?.selectTool(.arrowRight) }
    @objc private func arrowUpTool() { windowController?.selectTool(.arrowUp) }
    @objc private func arrowDownTool() { windowController?.selectTool(.arrowDown) }
    @objc private func star4Tool() { windowController?.selectTool(.star4) }
    @objc private func star5Tool() { windowController?.selectTool(.star5) }
    @objc private func calloutTool() { windowController?.selectTool(.callout) }
    @objc private func heartTool() { windowController?.selectTool(.heart) }
    @objc private func lightningTool() { windowController?.selectTool(.lightning) }
}
