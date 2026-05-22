import Foundation

public struct DocumentState: Equatable {
    public var strokes: [Stroke]
    public var nextID: StrokeID

    public init(strokes: [Stroke], nextID: StrokeID) {
        self.strokes = strokes
        self.nextID = nextID
    }
}

public protocol Command: Sendable {
    func apply(to state: inout DocumentState)
    func revert(from state: inout DocumentState)
}

public struct AddStroke: Command {
    public let stroke: Stroke

    public init(stroke: Stroke) { self.stroke = stroke }

    public func apply(to state: inout DocumentState) {
        state.strokes.append(stroke)
        if stroke.id >= state.nextID {
            state.nextID = stroke.id + 1
        }
    }

    public func revert(from state: inout DocumentState) {
        state.strokes.removeAll(where: { $0.id == stroke.id })
    }
}

public struct EraseStrokes: Command {
    public let removed: [Stroke]

    public init(removed: [Stroke]) { self.removed = removed }

    public func apply(to state: inout DocumentState) {
        let removedIDs = Set(removed.map(\.id))
        state.strokes.removeAll(where: { removedIDs.contains($0.id) })
    }

    public func revert(from state: inout DocumentState) {
        var rebuilt = state.strokes + removed
        rebuilt.sort(by: { $0.id < $1.id })
        state.strokes = rebuilt
    }
}

public struct Clear: Command {
    public let removed: [Stroke]

    public init(removed: [Stroke]) { self.removed = removed }

    public func apply(to state: inout DocumentState) {
        state.strokes.removeAll()
    }

    public func revert(from state: inout DocumentState) {
        state.strokes = removed
    }
}
