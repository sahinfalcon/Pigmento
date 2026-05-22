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
