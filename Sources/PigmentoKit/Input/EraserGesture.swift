import Foundation

@MainActor
public final class EraserGesture {
    public private(set) var stagedIDs: Set<StrokeID> = []
    public private(set) var isActive: Bool = false

    public init() {}

    public func begin(at canvasPoint: CanvasPoint, document: Document, editor: EditorState) {
        stagedIDs.removeAll()
        isActive = true
        stageStrokes(near: canvasPoint, document: document, editor: editor)
    }

    public func append(at canvasPoint: CanvasPoint, document: Document, editor: EditorState) {
        guard isActive else { return }
        stageStrokes(near: canvasPoint, document: document, editor: editor)
    }

    @discardableResult
    public func end(document: Document) -> Int {
        let removed = stagedIDs
        let count = removed.count
        stagedIDs.removeAll()
        isActive = false
        if !removed.isEmpty {
            document.eraseStrokes(ids: Array(removed))
        }
        return count
    }

    public func cancel() {
        stagedIDs.removeAll()
        isActive = false
    }

    private func stageStrokes(near canvasPoint: CanvasPoint, document: Document, editor: EditorState) {
        let radius = Stroke.radius(forWidthLevel: editor.widthLevel)
        let nearby = document.visibleStrokeIDs(in: CanvasRect(
            origin: .init(x: canvasPoint.x - radius, y: canvasPoint.y - radius),
            size:   .init(x: radius * 2, y: radius * 2)
        ))
        for id in nearby {
            stagedIDs.insert(id)
        }
    }
}
