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

    private static func labeledField(_ label: String, value: String) -> (container: NSView, field: NSTextField) {
        let field = NSTextField(frame: CGRect(x: 0, y: 0, width: 120, height: 24))
        field.stringValue = value
        field.translatesAutoresizingMaskIntoConstraints = false
        field.widthAnchor.constraint(equalToConstant: 120).isActive = true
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
        label.widthAnchor.constraint(equalToConstant: 110).isActive = true
        stack.addArrangedSubview(label)
        stack.addArrangedSubview(view)
        return stack
    }

    private static func formView(_ rows: [NSView]) -> NSView {
        let height = CGFloat(rows.count * 30 + max(0, rows.count - 1) * 8)
        let container = NSView(frame: CGRect(x: 0, y: 0, width: 260, height: height))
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
