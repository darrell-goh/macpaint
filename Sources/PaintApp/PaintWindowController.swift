import AppKit
import PaintCore
import UniformTypeIdentifiers

final class PaintWindowController: NSWindowController {
    private var paintDocument = PaintDocument()
    private let canvasView = PaintCanvasView(frame: .zero)
    private let scrollView = NSScrollView()
    private let toolbar = NSStackView()
    private let statusLabel = NSTextField(labelWithString: "")
    private let layersStack = NSStackView()
    private let toolPopup = NSPopUpButton()
    private let brushPopup = NSPopUpButton()
    private let outlinePopup = NSPopUpButton()
    private let fillPopup = NSPopUpButton()
    private let primaryWell = NSColorWell()
    private let secondaryWell = NSColorWell()
    private let sizeSlider = NSSlider(value: 2, minValue: 1, maxValue: 72, target: nil, action: nil)
    private let opacitySlider = NSSlider(value: 1, minValue: 0.05, maxValue: 1, target: nil, action: nil)
    private let toleranceSlider = NSSlider(value: 0, minValue: 0, maxValue: 100, target: nil, action: nil)
    private let zoomSlider = NSSlider(value: 1, minValue: 0.1, maxValue: 8, target: nil, action: nil)
    private var isSyncingControls = false
    private let paletteColors: [RGBAColor] = [
        .black,
        .white,
        RGBAColor(r: 127, g: 127, b: 127),
        RGBAColor(r: 195, g: 195, b: 195),
        RGBAColor(r: 136, g: 0, b: 21),
        RGBAColor(r: 237, g: 28, b: 36),
        RGBAColor(r: 255, g: 127, b: 39),
        RGBAColor(r: 255, g: 242, b: 0),
        RGBAColor(r: 34, g: 177, b: 76),
        RGBAColor(r: 0, g: 162, b: 232),
        RGBAColor(r: 63, g: 72, b: 204),
        RGBAColor(r: 163, g: 73, b: 164),
        RGBAColor(r: 185, g: 122, b: 87),
        RGBAColor(r: 255, g: 201, b: 14),
        RGBAColor(r: 181, g: 230, b: 29),
        RGBAColor(r: 153, g: 217, b: 234),
        RGBAColor(r: 112, g: 146, b: 190),
        RGBAColor(r: 200, g: 191, b: 231)
    ]

    convenience init() {
        let window = NSWindow(
            contentRect: CGRect(x: 80, y: 80, width: 1240, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Paint"
        window.minSize = CGSize(width: 880, height: 560)
        self.init(window: window)
        window.delegate = self
        setupUI()
        syncFromDocument()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .width
        root.distribution = .fill
        root.spacing = 0
        root.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            root.topAnchor.constraint(equalTo: contentView.topAnchor),
            root.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])

        setupToolbar()
        root.addArrangedSubview(toolbar)
        toolbar.widthAnchor.constraint(equalTo: contentView.widthAnchor).isActive = true

        let body = NSStackView()
        body.orientation = .horizontal
        body.alignment = .height
        body.distribution = .fill
        body.spacing = 0
        body.setContentHuggingPriority(.defaultLow, for: .vertical)
        body.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        root.addArrangedSubview(body)

        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = false
        scrollView.documentView = canvasView
        scrollView.borderType = .bezelBorder
        scrollView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        scrollView.setContentHuggingPriority(.defaultLow, for: .vertical)
        scrollView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        scrollView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        body.addArrangedSubview(scrollView)

        let layerPanel = makeLayerPanel()
        layerPanel.setContentHuggingPriority(.required, for: .horizontal)
        layerPanel.setContentCompressionResistancePriority(.required, for: .horizontal)
        body.addArrangedSubview(layerPanel)
        layerPanel.widthAnchor.constraint(equalToConstant: 190).isActive = true

        statusLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        statusLabel.lineBreakMode = .byTruncatingTail
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.heightAnchor.constraint(equalToConstant: 24).isActive = true
        statusLabel.backgroundColor = .controlBackgroundColor
        root.addArrangedSubview(statusLabel)

        canvasView.onOperationStarted = { [weak self] in
            guard let self else { return }
            self.paintDocument.history.push(self.paintDocument.model)
        }
        canvasView.onModelChanged = { [weak self] model in
            self?.paintDocument.model = model
            self?.paintDocument.isModified = true
            self?.syncFromDocument(updateCanvas: false)
        }
        canvasView.onColorPicked = { [weak self] color in
            self?.primaryWell.color = color.nsColor
            self?.paintDocument.model.settings.primaryColor = color
            self?.syncFromDocument()
        }
        canvasView.onTextRequested = { [weak self] rect in
            guard let self, let text = PaintDialogs.text(prompt: "Text") else { return }
            self.mutate { $0.drawText(text, in: rect) }
        }
        canvasView.onZoomRequested = { [weak self] zoom in
            self?.setZoom(zoom)
        }
        canvasView.onStatusChanged = { [weak self] text in
            self?.statusLabel.stringValue = "\(text)  \(self?.paintDocument.isModified == true ? "Modified" : "Saved")"
        }
        canvasView.onCutRequested = { [weak self] in self?.cut() }
        canvasView.onCopyRequested = { [weak self] in self?.copySelection() }
        canvasView.onPasteRequested = { [weak self] in self?.paste() }
        canvasView.onDeleteRequested = { [weak self] in self?.deleteSelection() }
        canvasView.onCropRequested = { [weak self] in self?.crop() }
    }

    private func setupToolbar() {
        toolbar.orientation = .vertical
        toolbar.spacing = 6
        toolbar.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbar.alignment = .leading
        toolbar.distribution = .fill
        toolbar.setContentHuggingPriority(.required, for: .vertical)
        toolbar.setContentCompressionResistancePriority(.required, for: .vertical)
        toolbar.heightAnchor.constraint(equalToConstant: 202).isActive = true

        let fileRow = NSStackView()
        fileRow.orientation = .horizontal
        fileRow.spacing = 6
        fileRow.alignment = .centerY
        [
            commandButton("New", #selector(newFile), symbol: "doc"),
            commandButton("Open", #selector(openFile), symbol: "folder"),
            commandButton("Save", #selector(saveFile), symbol: "square.and.arrow.down"),
            commandButton("Export", #selector(exportFile), symbol: "square.and.arrow.up"),
            separator(),
            commandButton("Undo", #selector(undo), symbol: "arrow.uturn.backward"),
            commandButton("Redo", #selector(redo), symbol: "arrow.uturn.forward"),
            separator(),
            commandButton("Cut", #selector(cut), symbol: "scissors"),
            commandButton("Copy", #selector(copySelection), symbol: "doc.on.doc"),
            commandButton("Paste", #selector(paste), symbol: "clipboard"),
            commandButton("Crop", #selector(crop), symbol: "crop"),
            commandButton("Resize", #selector(resizeAndSkew), symbol: "arrow.up.left.and.arrow.down.right"),
            commandButton("Props", #selector(imageProperties), symbol: "info.circle")
        ].forEach(fileRow.addArrangedSubview)

        let toolRow = NSStackView()
        toolRow.orientation = .horizontal
        toolRow.spacing = 8
        toolRow.alignment = .centerY

        PaintTool.allCases.forEach { toolPopup.addItem(withTitle: $0.rawValue) }
        toolPopup.target = self
        toolPopup.action = #selector(toolChanged)
        toolPopup.widthAnchor.constraint(equalToConstant: 150).isActive = true

        BrushKind.allCases.forEach { brushPopup.addItem(withTitle: $0.rawValue.capitalized) }
        brushPopup.target = self
        brushPopup.action = #selector(brushChanged)

        OutlineStyle.allCases.forEach { outlinePopup.addItem(withTitle: $0.rawValue.capitalized) }
        outlinePopup.target = self
        outlinePopup.action = #selector(outlineChanged)

        FillStyle.allCases.forEach { fillPopup.addItem(withTitle: $0.rawValue.capitalized) }
        fillPopup.target = self
        fillPopup.action = #selector(fillChanged)

        primaryWell.color = .black
        primaryWell.target = self
        primaryWell.action = #selector(primaryColorChanged)
        secondaryWell.color = .white
        secondaryWell.target = self
        secondaryWell.action = #selector(secondaryColorChanged)

        sizeSlider.target = self
        sizeSlider.action = #selector(sizeChanged)
        sizeSlider.widthAnchor.constraint(equalToConstant: 130).isActive = true
        opacitySlider.target = self
        opacitySlider.action = #selector(opacityChanged)
        opacitySlider.widthAnchor.constraint(equalToConstant: 110).isActive = true
        toleranceSlider.target = self
        toleranceSlider.action = #selector(toleranceChanged)
        toleranceSlider.widthAnchor.constraint(equalToConstant: 110).isActive = true
        zoomSlider.target = self
        zoomSlider.action = #selector(zoomChanged)
        zoomSlider.widthAnchor.constraint(equalToConstant: 110).isActive = true

        [
            label("Tool"), toolPopup,
            label("Brush"), brushPopup,
            label("Color 1"), primaryWell,
            label("Color 2"), secondaryWell,
            label("Size"), sizeSlider,
            label("Opacity"), opacitySlider
        ].forEach(toolRow.addArrangedSubview)

        let settingsRow = NSStackView()
        settingsRow.orientation = .horizontal
        settingsRow.spacing = 8
        settingsRow.alignment = .centerY

        [
            label("Fill Tol"), toleranceSlider,
            label("Outline"), outlinePopup,
            label("Fill"), fillPopup,
            label("Zoom"), zoomSlider
        ].forEach(settingsRow.addArrangedSubview)

        let transformRow = NSStackView()
        transformRow.orientation = .horizontal
        transformRow.spacing = 6
        [
            commandButton("Rotate Right", #selector(rotateRight), symbol: "rotate.right"),
            commandButton("Rotate Left", #selector(rotateLeft), symbol: "rotate.left"),
            commandButton("Rotate 180", #selector(rotate180), symbol: "arrow.triangle.2.circlepath"),
            commandButton("Flip H", #selector(flipHorizontal), symbol: "arrow.left.and.right"),
            commandButton("Flip V", #selector(flipVertical), symbol: "arrow.up.and.down"),
            separator(),
            commandButton("Select All", #selector(selectAllCanvas), symbol: "rectangle.dashed"),
            commandButton("Delete Sel", #selector(deleteSelection), symbol: "trash")
        ].forEach(transformRow.addArrangedSubview)

        let viewRow = NSStackView()
        viewRow.orientation = .horizontal
        viewRow.spacing = 6
        [
            commandButton("Grid", #selector(toggleGrid), symbol: "grid"),
            commandButton("Rulers", #selector(toggleRulers), symbol: "ruler"),
            commandButton("Actual", #selector(actualSize), symbol: "viewfinder"),
            commandButton("Fit", #selector(fitToWindow), symbol: "arrow.up.left.and.arrow.down.right")
        ].forEach(viewRow.addArrangedSubview)

        let paletteRow = NSStackView()
        paletteRow.orientation = .horizontal
        paletteRow.spacing = 5
        paletteRow.alignment = .centerY
        paletteRow.addArrangedSubview(label("Colors"))
        for (index, color) in paletteColors.enumerated() {
            paletteRow.addArrangedSubview(paletteButton(color: color, tag: index))
        }
        paletteRow.addArrangedSubview(commandButton("Edit Colors", #selector(editColors), symbol: "paintpalette"))

        toolbar.addArrangedSubview(fileRow)
        toolbar.addArrangedSubview(toolRow)
        toolbar.addArrangedSubview(settingsRow)
        toolbar.addArrangedSubview(transformRow)
        toolbar.addArrangedSubview(viewRow)
        toolbar.addArrangedSubview(paletteRow)
    }

    private func makeLayerPanel() -> NSView {
        let panel = NSStackView()
        panel.orientation = .vertical
        panel.alignment = .centerX
        panel.distribution = .fill
        panel.spacing = 8
        panel.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        let title = NSTextField(labelWithString: "Layers")
        title.font = .boldSystemFont(ofSize: 13)
        panel.addArrangedSubview(title)

        let buttons = NSStackView()
        buttons.orientation = .horizontal
        buttons.spacing = 4
        [
            commandButton("", #selector(addLayer), symbol: "plus"),
            commandButton("Dup", #selector(duplicateLayer), symbol: "doc.on.doc"),
            commandButton("", #selector(deleteLayer), symbol: "minus")
        ].forEach(buttons.addArrangedSubview)
        panel.addArrangedSubview(buttons)

        let orderButtons = NSStackView()
        orderButtons.orientation = .horizontal
        orderButtons.spacing = 4
        [
            commandButton("Up", #selector(moveLayerUp), symbol: "arrow.up"),
            commandButton("Down", #selector(moveLayerDown), symbol: "arrow.down")
        ].forEach(orderButtons.addArrangedSubview)
        panel.addArrangedSubview(orderButtons)

        let layerEditButtons = NSStackView()
        layerEditButtons.orientation = .horizontal
        layerEditButtons.spacing = 4
        [
            commandButton("Merge", #selector(mergeLayerDown), symbol: "square.stack.3d.down.right"),
            commandButton("Rename", #selector(renameLayer), symbol: "pencil")
        ].forEach(layerEditButtons.addArrangedSubview)
        panel.addArrangedSubview(layerEditButtons)

        layersStack.orientation = .vertical
        layersStack.spacing = 4
        panel.addArrangedSubview(layersStack)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .vertical)
        spacer.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        panel.addArrangedSubview(spacer)
        return panel
    }

    private func syncFromDocument(updateCanvas: Bool = true) {
        if updateCanvas {
            canvasView.model = paintDocument.model
        }
        syncControlsFromDocument()
        refreshLayerPanel()
        updateWindowTitle()
        statusLabel.stringValue = "\(paintDocument.model.width)x\(paintDocument.model.height)  \(Int(canvasView.zoom * 100))%  \(paintDocument.isModified ? "Modified" : "Saved")"
    }

    private func syncControlsFromDocument() {
        isSyncingControls = true
        defer { isSyncingControls = false }
        let settings = paintDocument.model.settings
        toolPopup.selectItem(withTitle: settings.tool.rawValue)
        brushPopup.selectItem(withTitle: settings.brushKind.rawValue.capitalized)
        outlinePopup.selectItem(withTitle: settings.outlineStyle.rawValue.capitalized)
        fillPopup.selectItem(withTitle: settings.fillStyle.rawValue.capitalized)
        primaryWell.color = settings.primaryColor.nsColor
        secondaryWell.color = settings.secondaryColor.nsColor
        sizeSlider.doubleValue = settings.strokeWidth
        opacitySlider.doubleValue = settings.opacity
        toleranceSlider.doubleValue = settings.fillTolerance
        zoomSlider.doubleValue = Double(canvasView.zoom)
    }

    private func refreshLayerPanel() {
        layersStack.arrangedSubviews.forEach { view in
            layersStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        for index in paintDocument.model.layers.indices.reversed() {
            let layer = paintDocument.model.layers[index]
            let row = NSStackView()
            row.orientation = .horizontal
            row.spacing = 4
            let visibility = NSButton(title: layer.visible ? "●" : "○", target: self, action: #selector(toggleLayerVisibility(_:)))
            visibility.tag = index
            visibility.widthAnchor.constraint(equalToConstant: 28).isActive = true
            let select = NSButton(title: "\(index == paintDocument.model.activeLayerIndex ? ">" : " ") \(layer.name)", target: self, action: #selector(selectLayer(_:)))
            select.tag = index
            select.alignment = .left
            row.addArrangedSubview(visibility)
            row.addArrangedSubview(select)
            layersStack.addArrangedSubview(row)
        }
    }

    private func updateWindowTitle() {
        let name = paintDocument.fileURL?.lastPathComponent ?? "Untitled"
        window?.title = "\(paintDocument.isModified ? "● " : "")\(name) - Paint"
    }

    private func mutate(_ operation: (inout CanvasModel) -> Void) {
        paintDocument.perform(operation)
        syncFromDocument()
    }

    private func setSettings(_ update: (inout ToolSettings) -> Void) {
        update(&paintDocument.model.settings)
        canvasView.model = paintDocument.model
        window?.invalidateCursorRects(for: canvasView)
    }

    private func label(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11)
        return label
    }

    private func commandButton(_ title: String, _ action: Selector, symbol: String? = nil) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.controlSize = .small
        button.toolTip = title.isEmpty ? nil : title
        if let symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: title) {
            button.image = image
            button.imagePosition = title.isEmpty ? .imageOnly : .imageLeading
        }
        return button
    }

    private func paletteButton(color: RGBAColor, tag: Int) -> NSButton {
        let button = NSButton(title: "", target: self, action: #selector(paletteColorSelected(_:)))
        button.bezelStyle = .regularSquare
        button.controlSize = .small
        button.tag = tag
        button.toolTip = "Click for Color 1, Option-click for Color 2"
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: 22).isActive = true
        button.heightAnchor.constraint(equalToConstant: 22).isActive = true
        button.wantsLayer = true
        button.layer?.backgroundColor = color.nsColor.cgColor
        button.layer?.borderColor = NSColor.separatorColor.cgColor
        button.layer?.borderWidth = 1
        return button
    }

    private func separator() -> NSView {
        let view = NSBox()
        view.boxType = .separator
        view.widthAnchor.constraint(equalToConstant: 1).isActive = true
        return view
    }

    @objc func newFile() {
        guard confirmCloseIfNeeded() else { return }
        paintDocument = PaintDocument()
        syncFromDocument()
    }

    @objc func openFile() {
        guard confirmCloseIfNeeded() else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = allowedOpenTypes()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let model = url.pathExtension.lowercased() == ImageCodec.projectExtension
                ? try ProjectFile.load(from: url)
                : try ImageCodec.modelFromImage(at: url)
            paintDocument = PaintDocument(model: model)
            paintDocument.markSaved(at: url)
            syncFromDocument()
        } catch {
            PaintDialogs.showError(error)
        }
    }

    @objc func saveFile() {
        _ = saveFileIfNeeded()
    }

    @discardableResult
    private func saveFileIfNeeded() -> Bool {
        if let url = paintDocument.fileURL {
            do {
                try saveCurrentDocument(to: url, markSaved: true)
                return true
            } catch {
                PaintDialogs.showError(error)
                return false
            }
        } else {
            return saveUsingPanel(
                allowedTypes: allSavableTypes(),
                defaultExtension: "png",
                markSaved: true
            )
        }
    }

    @objc func saveAsFile() {
        _ = saveUsingPanel(
            allowedTypes: allSavableTypes(),
            defaultExtension: "png",
            markSaved: true
        )
    }

    @objc func saveAsPNG() { _ = saveImageAs(fileExtension: "png", type: .png, markSaved: true) }
    @objc func saveAsJPEG() { _ = saveImageAs(fileExtension: "jpg", type: .jpeg, markSaved: true) }
    @objc func saveAsBMP() { _ = saveImageAs(fileExtension: "bmp", type: .bmp, markSaved: true) }
    @objc func saveAsGIF() { _ = saveImageAs(fileExtension: "gif", type: .gif, markSaved: true) }
    @objc func saveAsTIFF() { _ = saveImageAs(fileExtension: "tiff", type: .tiff, markSaved: true) }

    @objc func saveProjectAs() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [projectType()]
        panel.nameFieldStringValue = defaultSaveName(withExtension: ImageCodec.projectExtension)
        panel.canSelectHiddenExtension = true
        panel.isExtensionHidden = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try ProjectFile.save(paintDocument.model, to: url)
            paintDocument.markSaved(at: url)
            syncFromDocument()
        } catch {
            PaintDialogs.showError(error)
        }
    }

    @objc func exportFile() {
        _ = saveUsingPanel(
            allowedTypes: allowedExportTypes(),
            defaultExtension: "png",
            markSaved: false
        )
    }

    @objc func exportPNG() { _ = saveImageAs(fileExtension: "png", type: .png, markSaved: false) }
    @objc func exportJPEG() { _ = saveImageAs(fileExtension: "jpg", type: .jpeg, markSaved: false) }
    @objc func exportBMP() { _ = saveImageAs(fileExtension: "bmp", type: .bmp, markSaved: false) }
    @objc func exportGIF() { _ = saveImageAs(fileExtension: "gif", type: .gif, markSaved: false) }
    @objc func exportTIFF() { _ = saveImageAs(fileExtension: "tiff", type: .tiff, markSaved: false) }

    @objc func pageSetup() {
        NSPageLayout().runModal()
    }

    @objc func printImage() {
        let image = paintDocument.model.composite().nsImage()
        let imageView = NSImageView(frame: CGRect(x: 0, y: 0, width: paintDocument.model.width, height: paintDocument.model.height))
        imageView.image = image
        imageView.imageScaling = .scaleProportionallyUpOrDown
        NSPrintOperation(view: imageView).run()
    }

    @objc func undo() { paintDocument.undo(); syncFromDocument() }
    @objc func redo() { paintDocument.redo(); syncFromDocument() }

    @objc func cut() {
        paintDocument.history.push(paintDocument.model)
        if let buffer = paintDocument.model.cutSelection() {
            PaintPasteboard.write(ClipboardPayload(image: buffer))
            paintDocument.isModified = true
            syncFromDocument()
        }
    }

    @objc func copySelection() {
        PaintPasteboard.write(ClipboardPayload(image: paintDocument.model.activeLayerSelectionImage()))
    }

    @objc func copyVisibleLayers() {
        PaintPasteboard.write(ClipboardPayload(image: paintDocument.model.visibleSelectionImage()))
    }

    @objc func paste() {
        guard let buffer = PaintPasteboard.readImage() else { return }
        mutate { $0.paste(buffer) }
    }

    @objc func pasteFromFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = allowedExportTypes()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let imported = try ImageCodec.modelFromImage(at: url)
            guard let buffer = imported.layers.first?.buffer else { return }
            mutate { $0.paste(buffer) }
        } catch {
            PaintDialogs.showError(error)
        }
    }

    @objc func deleteSelection() {
        mutate { $0.deleteSelection() }
    }

    @objc func selectAllCanvas() {
        mutate { $0.selectAll() }
    }

    @objc func toggleTransparentSelection() {
        let nextValue = !paintDocument.model.settings.transparentSelection
        if paintDocument.model.selection != nil {
            paintDocument.history.push(paintDocument.model)
            paintDocument.model.selection?.transparentSelection = nextValue
            paintDocument.model.selection?.transparentColor = paintDocument.model.settings.secondaryColor
            paintDocument.isModified = true
        }
        paintDocument.model.settings.transparentSelection = nextValue
        syncFromDocument()
    }

    @objc func crop() {
        mutate { $0.cropToSelection() }
    }

    @objc func resizeAndSkew() {
        guard let result = PaintDialogs.resizeSkewDialog(width: paintDocument.model.width, height: paintDocument.model.height) else { return }
        mutate {
            $0.resizeImage(width: result.0, height: result.1)
            if abs(result.2) > 0.001 || abs(result.3) > 0.001 {
                $0.skewImage(horizontalDegrees: result.2, verticalDegrees: result.3)
            }
        }
    }

    @objc func imageProperties() {
        guard let props = PaintDialogs.propertiesDialog(model: paintDocument.model) else { return }
        mutate {
            $0.resizeCanvas(width: props.0, height: props.1)
            $0.backgroundColor = props.2
            $0.backgroundVisible = props.3
        }
    }

    @objc func rotateRight() { mutate { $0.rotateRight() } }
    @objc func rotateLeft() { mutate { $0.rotateLeft() } }
    @objc func rotate180() { mutate { $0.rotate180() } }
    @objc func flipHorizontal() { mutate { $0.flipHorizontal() } }
    @objc func flipVertical() { mutate { $0.flipVertical() } }
    @objc func zoomIn() { setZoom(canvasView.zoom * 1.25) }
    @objc func zoomOut() { setZoom(canvasView.zoom / 1.25) }
    @objc func actualSize() { setZoom(1) }

    @objc func fitToWindow() {
        let visible = scrollView.contentView.bounds
        let zx = visible.width / CGFloat(paintDocument.model.width)
        let zy = visible.height / CGFloat(paintDocument.model.height)
        setZoom(max(0.1, min(zx, zy)))
    }

    @objc func toggleGrid() { canvasView.showGrid.toggle() }
    @objc func toggleRulers() { canvasView.showRulers.toggle() }
    @objc func toggleStatusBar() { statusLabel.isHidden.toggle() }
    @objc func toggleToolbar() { toolbar.isHidden.toggle() }
    @objc func editColors() { primaryWell.performClick(nil) }

    @objc func addLayer() { mutate { $0.addLayer() } }
    @objc func duplicateLayer() { mutate { $0.duplicateLayer() } }
    @objc func renameLayer() {
        let current = paintDocument.model.activeLayer.name
        guard let name = PaintDialogs.text(prompt: "Rename Layer", defaultValue: current) else { return }
        mutate { $0.renameActiveLayer(name.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }
    @objc func deleteLayer() { mutate { $0.deleteLayer() } }
    @objc func mergeLayerDown() { mutate { $0.mergeLayerDown() } }
    @objc func moveLayerUp() { mutate { $0.moveLayerUp() } }
    @objc func moveLayerDown() { mutate { $0.moveLayerDown() } }

    @objc func textSettings() {
        guard let settings = PaintDialogs.textSettingsDialog(settings: paintDocument.model.settings) else { return }
        setSettings { $0 = settings }
        syncFromDocument()
    }

    func selectTool(_ tool: PaintTool) {
        setSettings { $0.tool = tool }
        syncControlsFromDocument()
    }

    @objc private func toggleLayerVisibility(_ sender: NSButton) {
        mutate { $0.toggleLayerVisibility(index: sender.tag) }
    }

    @objc private func selectLayer(_ sender: NSButton) {
        paintDocument.model.activeLayerIndex = sender.tag
        syncFromDocument()
    }

    @objc private func toolChanged() {
        guard !isSyncingControls else { return }
        let tool = PaintTool.allCases[toolPopup.indexOfSelectedItem]
        setSettings { $0.tool = tool }
    }

    @objc private func brushChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.brushKind = BrushKind.allCases[brushPopup.indexOfSelectedItem] }
    }

    @objc private func outlineChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.outlineStyle = OutlineStyle.allCases[outlinePopup.indexOfSelectedItem] }
    }

    @objc private func fillChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.fillStyle = FillStyle.allCases[fillPopup.indexOfSelectedItem] }
    }

    @objc private func primaryColorChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.primaryColor = RGBAColor(nsColor: primaryWell.color) }
    }

    @objc private func secondaryColorChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.secondaryColor = RGBAColor(nsColor: secondaryWell.color) }
    }

    @objc private func paletteColorSelected(_ sender: NSButton) {
        guard paletteColors.indices.contains(sender.tag) else { return }
        let selected = paletteColors[sender.tag]
        let isSecondary = NSApp.currentEvent?.modifierFlags.contains(.option) == true
        setSettings {
            if isSecondary {
                $0.secondaryColor = selected
            } else {
                $0.primaryColor = selected
            }
        }
        syncControlsFromDocument()
    }

    @objc private func sizeChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.strokeWidth = sizeSlider.doubleValue }
    }

    @objc private func opacityChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.opacity = opacitySlider.doubleValue }
    }

    @objc private func toleranceChanged() {
        guard !isSyncingControls else { return }
        setSettings { $0.fillTolerance = toleranceSlider.doubleValue }
    }

    @objc private func zoomChanged() {
        guard !isSyncingControls else { return }
        setZoom(CGFloat(zoomSlider.doubleValue))
    }

    private func setZoom(_ zoom: CGFloat) {
        canvasView.setZoom(zoom)
        zoomSlider.doubleValue = canvasView.zoom
        syncFromDocument(updateCanvas: false)
    }

    private func saveCurrentDocument(to url: URL, markSaved: Bool) throws {
        if url.pathExtension.lowercased() == ImageCodec.projectExtension {
            try ProjectFile.save(paintDocument.model, to: url)
        } else {
            try ImageCodec.export(model: paintDocument.model, to: url)
        }
        if markSaved {
            paintDocument.markSaved(at: url)
        }
        syncFromDocument()
    }

    @discardableResult
    private func saveUsingPanel(allowedTypes: [UTType], defaultExtension: String, markSaved: Bool) -> Bool {
        let panel = NSSavePanel()
        panel.allowedContentTypes = allowedTypes
        panel.nameFieldStringValue = defaultSaveName(withExtension: defaultExtension)
        panel.canSelectHiddenExtension = true
        panel.isExtensionHidden = false
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        do {
            try saveCurrentDocument(to: url, markSaved: markSaved)
            return true
        } catch {
            PaintDialogs.showError(error)
            return false
        }
    }

    @discardableResult
    private func saveImageAs(fileExtension: String, type: UTType, markSaved: Bool) -> Bool {
        saveUsingPanel(allowedTypes: [type], defaultExtension: fileExtension, markSaved: markSaved)
    }

    private func defaultSaveName(withExtension fileExtension: String) -> String {
        let baseName = paintDocument.fileURL?.deletingPathExtension().lastPathComponent ?? "Untitled"
        return "\(baseName).\(fileExtension)"
    }

    private func allowedOpenTypes() -> [UTType] {
        allowedExportTypes() + [projectType()]
    }

    private func allSavableTypes() -> [UTType] {
        allowedExportTypes() + [projectType()]
    }

    private func allowedExportTypes() -> [UTType] {
        [.png, .jpeg, .tiff, .bmp, .gif].compactMap { $0 }
    }

    private func projectType() -> UTType {
        UTType(filenameExtension: ImageCodec.projectExtension) ?? .package
    }

    func confirmCloseIfNeeded() -> Bool {
        guard paintDocument.isModified else { return true }

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Do you want to save changes to \(paintDocument.fileURL?.lastPathComponent ?? "Untitled")?"
        alert.informativeText = "Your changes will be lost if you don't save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Don't Save")
        alert.addButton(withTitle: "Cancel")

        switch alert.runModal() {
        case .alertFirstButtonReturn:
            return saveFileIfNeeded()
        case .alertSecondButtonReturn:
            return true
        default:
            return false
        }
    }
}

extension PaintWindowController: NSWindowDelegate {
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        confirmCloseIfNeeded()
    }
}
