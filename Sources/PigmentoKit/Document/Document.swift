import Foundation

public final class Document {
    public private(set) var state: DocumentState
    public var camera: ViewportCamera
    private var undoStack: UndoStack
    private let quadtree: StrokeQuadtree
    public var didChange: (() -> Void)?

    public init(
        viewportSize: ScreenSize,
        initialState: DocumentState = DocumentState(strokes: [], nextID: 1),
        camera: ViewportCamera? = nil,
        undoCapacity: Int = 1000,
        quadtreeBounds: CanvasRect = CanvasRect(origin: .init(x: -1_000_000_000, y: -1_000_000_000), size: .init(x: 2_000_000_000, y: 2_000_000_000))
    ) {
        self.state = initialState
        self.camera = camera ?? ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0, viewportSize: viewportSize)
        self.undoStack = UndoStack(capacity: undoCapacity)
        self.quadtree = StrokeQuadtree(rootBounds: quadtreeBounds)
        for s in initialState.strokes {
            self.quadtree.insert(id: s.id, bounds: s.bounds)
        }
    }

    public var canUndo: Bool { undoStack.canUndo }
    public var canRedo: Bool { undoStack.canRedo }

    public func allocateStrokeID() -> StrokeID {
        let id = state.nextID
        state.nextID += 1
        return id
    }

    public func addStroke(_ stroke: Stroke) {
        let cmd = AddStroke(stroke: stroke)
        undoStack.push(cmd, state: &state)
        quadtree.insert(id: stroke.id, bounds: stroke.bounds)
        didChange?()
    }

    public func eraseStrokes(ids: [StrokeID]) {
        let idSet = Set(ids)
        let removed = state.strokes.filter { idSet.contains($0.id) }
        guard !removed.isEmpty else { return }
        let cmd = EraseStrokes(removed: removed)
        undoStack.push(cmd, state: &state)
        for s in removed {
            quadtree.remove(id: s.id, bounds: s.bounds)
        }
        didChange?()
    }

    public func clearCanvas() {
        guard !state.strokes.isEmpty else { return }
        let removed = state.strokes
        let cmd = Clear(removed: removed)
        undoStack.push(cmd, state: &state)
        for s in removed {
            quadtree.remove(id: s.id, bounds: s.bounds)
        }
        didChange?()
    }

    public func undo() {
        let before = state.strokes
        undoStack.undo(state: &state)
        reconcileQuadtree(before: before, after: state.strokes)
        didChange?()
    }

    public func redo() {
        let before = state.strokes
        undoStack.redo(state: &state)
        reconcileQuadtree(before: before, after: state.strokes)
        didChange?()
    }

    public func visibleStrokeIDs(in rect: CanvasRect) -> [StrokeID] {
        quadtree.query(rect)
    }

    public func snapshot() -> DocumentSnapshot {
        DocumentSnapshot(strokes: state.strokes, camera: camera)
    }

    public func strokes(matching ids: [StrokeID]) -> [Stroke] {
        let set = Set(ids)
        return state.strokes.filter { set.contains($0.id) }
    }

    public func peekStrokeID() -> StrokeID { state.nextID }

    public func contentBoundingBox() -> CanvasRect? {
        guard let first = state.strokes.first else { return nil }
        var minX = first.bounds.minX
        var minY = first.bounds.minY
        var maxX = first.bounds.maxX
        var maxY = first.bounds.maxY
        for s in state.strokes.dropFirst() {
            if s.bounds.minX < minX { minX = s.bounds.minX }
            if s.bounds.minY < minY { minY = s.bounds.minY }
            if s.bounds.maxX > maxX { maxX = s.bounds.maxX }
            if s.bounds.maxY > maxY { maxY = s.bounds.maxY }
        }
        return CanvasRect(
            origin: .init(x: minX, y: minY),
            size: .init(x: maxX - minX, y: maxY - minY)
        )
    }

    private func reconcileQuadtree(before: [Stroke], after: [Stroke]) {
        let beforeIDs = Set(before.map(\.id))
        let afterIDs  = Set(after.map(\.id))
        for s in before where !afterIDs.contains(s.id) {
            quadtree.remove(id: s.id, bounds: s.bounds)
        }
        for s in after where !beforeIDs.contains(s.id) {
            quadtree.insert(id: s.id, bounds: s.bounds)
        }
    }
}

public struct DocumentSnapshot: Sendable {
    public let strokes: [Stroke]
    public let camera: ViewportCamera

    public init(strokes: [Stroke], camera: ViewportCamera) {
        self.strokes = strokes
        self.camera = camera
    }
}
