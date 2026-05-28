import Foundation

public struct HistoryStack {
    private var undoStack: [CanvasModel] = []
    private var redoStack: [CanvasModel] = []
    public var maxDepth: Int

    public init(maxDepth: Int = 80) {
        self.maxDepth = maxDepth
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    public mutating func push(_ snapshot: CanvasModel) {
        undoStack.append(snapshot)
        if undoStack.count > maxDepth {
            undoStack.removeFirst()
        }
        redoStack.removeAll()
    }

    public mutating func undo(current: CanvasModel) -> CanvasModel? {
        guard let previous = undoStack.popLast() else { return nil }
        redoStack.append(current)
        return previous
    }

    public mutating func redo(current: CanvasModel) -> CanvasModel? {
        guard let next = redoStack.popLast() else { return nil }
        undoStack.append(current)
        return next
    }

    public mutating func removeAll() {
        undoStack.removeAll()
        redoStack.removeAll()
    }
}
