import AppKit
import PaintCore

@MainActor
enum PaintDialogs {
    static func showError(_ error: Error) {
        NSAlert(error: error).runModal()
    }

    static func text(prompt: String, defaultValue: String = "") -> String? {
        let alert = NSAlert()
        alert.messageText = prompt
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = defaultValue
        alert.accessoryView = field
        return alert.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
    }

    static func sizeDialog(title: String, width: Int, height: Int) -> (Int, Int)? {
        let alert = NSAlert()
        alert.messageText = title
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        let widthField = labeledField("Width", value: "\(width)")
        let heightField = labeledField("Height", value: "\(height)")
        alert.accessoryView = formView([widthField.container, heightField.container])
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        return (max(1, Int(widthField.field.stringValue) ?? width), max(1, Int(heightField.field.stringValue) ?? height))
    }

    static func resizeSkewDialog(width: Int, height: Int) -> (Int, Int, Double, Double)? {
        let alert = NSAlert()
        alert.messageText = "Resize and Skew"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        let widthField = labeledField("Width", value: "\(width)")
        let heightField = labeledField("Height", value: "\(height)")
        let hSkew = labeledField("Horizontal skew", value: "0")
        let vSkew = labeledField("Vertical skew", value: "0")
        alert.accessoryView = formView([widthField.container, heightField.container, hSkew.container, vSkew.container])
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        return (
            max(1, Int(widthField.field.stringValue) ?? width),
            max(1, Int(heightField.field.stringValue) ?? height),
            Double(hSkew.field.stringValue) ?? 0,
            Double(vSkew.field.stringValue) ?? 0
        )
    }

    static func propertiesDialog(model: CanvasModel) -> (Int, Int, RGBAColor, Bool)? {
        let alert = NSAlert()
        alert.messageText = "Image Properties"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        let widthField = labeledField("Width", value: "\(model.width)")
        let heightField = labeledField("Height", value: "\(model.height)")
        let colorWell = NSColorWell(frame: CGRect(x: 0, y: 0, width: 80, height: 28))
        colorWell.color = model.backgroundColor.nsColor
        let colorRow = row(label: "Background", view: colorWell)
        let visible = NSButton(checkboxWithTitle: "Show background", target: nil, action: nil)
        visible.state = model.backgroundVisible ? .on : .off
        alert.accessoryView = formView([widthField.container, heightField.container, colorRow, visible])
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        return (
            max(1, Int(widthField.field.stringValue) ?? model.width),
            max(1, Int(heightField.field.stringValue) ?? model.height),
            RGBAColor(nsColor: colorWell.color),
            visible.state == .on
        )
    }

    static func textSettingsDialog(settings: ToolSettings) -> ToolSettings? {
        let alert = NSAlert()
        alert.messageText = "Text Settings"
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")

        let fontField = labeledField("Font", value: settings.fontName)
        let sizeField = labeledField("Size", value: "\(Int(settings.fontSize))")
        let bold = NSButton(checkboxWithTitle: "Bold", target: nil, action: nil)
        bold.state = settings.bold ? .on : .off
        let italic = NSButton(checkboxWithTitle: "Italic", target: nil, action: nil)
        italic.state = settings.italic ? .on : .off
        let underline = NSButton(checkboxWithTitle: "Underline", target: nil, action: nil)
        underline.state = settings.underline ? .on : .off
        let opaque = NSButton(checkboxWithTitle: "Opaque background", target: nil, action: nil)
        opaque.state = settings.textOpaqueBackground ? .on : .off
        let alignment = NSPopUpButton(frame: CGRect(x: 0, y: 0, width: 140, height: 28))
        TextAlignment.allCases.forEach { alignment.addItem(withTitle: $0.title) }
        alignment.selectItem(withTitle: settings.textAlignment.title)

        alert.accessoryView = formView([
            fontField.container,
            sizeField.container,
            row(label: "Alignment", view: alignment),
            bold,
            italic,
            underline,
            opaque
        ])

        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        var updated = settings
        let fontName = fontField.field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.fontName = fontName.isEmpty ? NSFont.systemFont(ofSize: updated.fontSize).fontName : fontName
        updated.fontSize = max(1, Double(sizeField.field.stringValue) ?? settings.fontSize)
        updated.bold = bold.state == .on
        updated.italic = italic.state == .on
        updated.underline = underline.state == .on
        updated.textOpaqueBackground = opaque.state == .on
        updated.textAlignment = TextAlignment.allCases[alignment.indexOfSelectedItem]
        return updated
    }

    private static func labeledField(_ label: String, value: String) -> (container: NSView, field: NSTextField) {
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 170, height: 24))
        field.stringValue = value
        field.translatesAutoresizingMaskIntoConstraints = false
        field.widthAnchor.constraint(equalToConstant: 170).isActive = true
        field.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return (row(label: label, view: field), field)
    }

    private static func row(label text: String, view: NSView) -> NSView {
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 8
        stack.alignment = .centerY
        let label = NSTextField(labelWithString: text)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 130).isActive = true
        stack.addArrangedSubview(label)
        stack.addArrangedSubview(view)
        return stack
    }

    private static func formView(_ rows: [NSView]) -> NSView {
        let height = CGFloat(rows.count * 30 + max(0, rows.count - 1) * 8)
        let container = NSView(frame: CGRect(x: 0, y: 0, width: 340, height: height))
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 8
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        rows.forEach(stack.addArrangedSubview)
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        return container
    }
}
