import AppKit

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

    private func buildMenu() {
        let main = NSMenu()
        main.addItem(appMenu())
        main.addItem(fileMenu())
        main.addItem(editMenu())
        main.addItem(imageMenu())
        main.addItem(viewMenu())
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
        menu.addItem(menuItem("Save As Project...", #selector(saveProjectAs), "S"))
        menu.addItem(menuItem("Export...", #selector(exportFile), "e"))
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
        menu.addItem(menuItem("Delete Selection", #selector(deleteSelection), "\u{8}"))
        menu.addItem(menuItem("Select All", #selector(selectAll), "a"))
        item.submenu = menu
        return item
    }

    private func imageMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Image")
        menu.addItem(menuItem("Crop", #selector(crop), "k"))
        menu.addItem(menuItem("Resize and Skew...", #selector(resizeAndSkew), "w"))
        menu.addItem(menuItem("Image Properties...", #selector(imageProperties), "i"))
        menu.addItem(.separator())
        menu.addItem(menuItem("Rotate Right 90", #selector(rotateRight), "r"))
        menu.addItem(menuItem("Rotate Left 90", #selector(rotateLeft), "l"))
        menu.addItem(menuItem("Rotate 180", #selector(rotate180), ""))
        menu.addItem(menuItem("Flip Horizontal", #selector(flipHorizontal), "h"))
        menu.addItem(menuItem("Flip Vertical", #selector(flipVertical), "j"))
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
        menu.addItem(menuItem("Toggle Grid", #selector(toggleGrid), "g"))
        menu.addItem(menuItem("Toggle Rulers", #selector(toggleRulers), "r"))
        item.submenu = menu
        return item
    }

    private func layerMenu() -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "Layers")
        menu.addItem(menuItem("New Layer", #selector(addLayer), ""))
        menu.addItem(menuItem("Duplicate Layer", #selector(duplicateLayer), ""))
        menu.addItem(menuItem("Delete Layer", #selector(deleteLayer), ""))
        menu.addItem(menuItem("Merge Down", #selector(mergeLayerDown), ""))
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
    @objc private func saveProjectAs() { windowController?.saveProjectAs() }
    @objc private func exportFile() { windowController?.exportFile() }
    @objc private func undo() { windowController?.undo() }
    @objc private func redo() { windowController?.redo() }
    @objc private func cut() { windowController?.cut() }
    @objc private func copySelection() { windowController?.copySelection() }
    @objc private func copyVisibleLayers() { windowController?.copyVisibleLayers() }
    @objc private func paste() { windowController?.paste() }
    @objc private func deleteSelection() { windowController?.deleteSelection() }
    @objc private func selectAll() { windowController?.selectAllCanvas() }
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
    @objc private func addLayer() { windowController?.addLayer() }
    @objc private func duplicateLayer() { windowController?.duplicateLayer() }
    @objc private func deleteLayer() { windowController?.deleteLayer() }
    @objc private func mergeLayerDown() { windowController?.mergeLayerDown() }
    @objc private func moveLayerUp() { windowController?.moveLayerUp() }
    @objc private func moveLayerDown() { windowController?.moveLayerDown() }
}
