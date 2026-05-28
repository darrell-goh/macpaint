import Foundation

public struct PaintDocument {
    public var model: CanvasModel
    public var history: HistoryStack
    public var fileURL: URL?
    public var isModified: Bool

    public init(model: CanvasModel = CanvasModel()) {
        self.model = model
        self.history = HistoryStack()
        self.fileURL = nil
        self.isModified = false
    }

    public mutating func perform(_ operation: (inout CanvasModel) -> Void) {
        history.push(model)
        operation(&model)
        isModified = true
    }

    public mutating func undo() {
        guard let previous = history.undo(current: model) else { return }
        model = previous
        isModified = true
    }

    public mutating func redo() {
        guard let next = history.redo(current: model) else { return }
        model = next
        isModified = true
    }

    public mutating func markSaved(at url: URL? = nil) {
        if let url {
            fileURL = url
        }
        isModified = false
    }
}
