import Foundation

public struct UndoStack {
    public let capacity: Int
    private var applied: [any Command] = []
    private var redo: [any Command] = []

    public init(capacity: Int) {
        precondition(capacity > 0, "UndoStack capacity must be positive")
        self.capacity = capacity
    }

    public var count: Int { applied.count }
    public var canUndo: Bool { !applied.isEmpty }
    public var canRedo: Bool { !redo.isEmpty }

    public mutating func push(_ command: any Command, state: inout DocumentState) {
        command.apply(to: &state)
        applied.append(command)
        redo.removeAll()
        if applied.count > capacity {
            applied.removeFirst()
        }
    }

    public mutating func undo(state: inout DocumentState) {
        guard let command = applied.popLast() else { return }
        command.revert(from: &state)
        redo.append(command)
    }

    public mutating func redo(state: inout DocumentState) {
        guard let command = redo.popLast() else { return }
        command.apply(to: &state)
        applied.append(command)
    }
}
