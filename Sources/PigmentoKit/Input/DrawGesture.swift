import Foundation

@MainActor
public final class DrawGesture {
    private var builder: StrokeBuilder?
    private var activeID: StrokeID?
    private var activeColor: UInt8 = 0
    private var activeWidth: UInt8 = 1

    public init() {}

    public var isActive: Bool { builder != nil }
    public var activeStrokeID: StrokeID? { activeID }

    public func begin(at canvasPoint: CanvasPoint, time: Double, document: Document, editor: EditorState) {
        var newBuilder = StrokeBuilder()
        newBuilder.begin(at: canvasPoint, atTime: time)
        builder = newBuilder
        activeID = document.allocateStrokeID()
        activeColor = editor.colorIndex
        activeWidth = editor.widthLevel
    }

    public func append(at canvasPoint: CanvasPoint, time: Double) {
        guard builder != nil else { return }
        builder!.append(x: canvasPoint.x, y: canvasPoint.y, t: time)
    }

    public func liveStroke() -> Stroke? {
        guard let activeID, builder != nil else { return nil }
        return builder!.liveStroke(id: activeID, colorIndex: activeColor, widthLevel: activeWidth)
    }

    @discardableResult
    public func end(document: Document, editor: EditorState) -> Stroke? {
        guard var b = builder, let id = activeID else {
            return nil
        }
        let stroke = b.finalize(id: id, colorIndex: activeColor, widthLevel: activeWidth)
        builder = nil
        activeID = nil
        guard !stroke.samples.isEmpty else { return nil }
        document.addStroke(stroke)
        return stroke
    }

    public func cancel() {
        builder = nil
        activeID = nil
    }
}
