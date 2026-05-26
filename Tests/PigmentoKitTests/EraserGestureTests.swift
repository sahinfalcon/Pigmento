import Testing
@testable import PigmentoKit

@MainActor
private func makeDocWithStrokes(_ samples: [(StrokeID, CanvasPoint)]) -> (Document, EditorState) {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    for (id, pos) in samples {
        let s = Stroke(id: id, colorIndex: 0, widthLevel: 1, samples: [
            .init(x: Float(pos.x), y: Float(pos.y), t: 0, v: 0),
        ])
        doc.addStroke(s)
    }
    return (doc, editor)
}

@MainActor
@Test func eraserGestureStartsInactive() {
    let gesture = EraserGesture()
    #expect(!gesture.isActive)
    #expect(gesture.stagedIDs.isEmpty)
}

@MainActor
@Test func eraserGestureStagesStrokesUnderCursor() {
    let (doc, editor) = makeDocWithStrokes([
        (1, .init(x: 10, y: 10)),
        (2, .init(x: 500, y: 500)),
    ])
    let gesture = EraserGesture()
    gesture.begin(at: .init(x: 10, y: 10), document: doc, editor: editor)
    #expect(gesture.isActive)
    #expect(gesture.stagedIDs.contains(1))
    #expect(!gesture.stagedIDs.contains(2))
}

@MainActor
@Test func eraserGestureAppendStagesAdditionalStrokes() {
    let (doc, editor) = makeDocWithStrokes([
        (1, .init(x: 10, y: 10)),
        (2, .init(x: 50, y: 10)),
    ])
    let gesture = EraserGesture()
    gesture.begin(at: .init(x: 10, y: 10), document: doc, editor: editor)
    gesture.append(at: .init(x: 50, y: 10), document: doc, editor: editor)
    #expect(gesture.stagedIDs.contains(1))
    #expect(gesture.stagedIDs.contains(2))
}

@MainActor
@Test func eraserGestureEndCommitsAsSingleEraseCommand() {
    let (doc, editor) = makeDocWithStrokes([
        (1, .init(x: 10, y: 10)),
        (2, .init(x: 12, y: 10)),
    ])
    let gesture = EraserGesture()
    gesture.begin(at: .init(x: 10, y: 10), document: doc, editor: editor)
    gesture.append(at: .init(x: 12, y: 10), document: doc, editor: editor)
    let removedCount = gesture.end(document: doc)
    #expect(removedCount == 2)
    #expect(doc.state.strokes.isEmpty)
    doc.undo()
    #expect(doc.state.strokes.count == 2)
}

@MainActor
@Test func eraserGestureCancelClearsStagingWithoutErasing() {
    let (doc, editor) = makeDocWithStrokes([
        (1, .init(x: 10, y: 10)),
    ])
    let gesture = EraserGesture()
    gesture.begin(at: .init(x: 10, y: 10), document: doc, editor: editor)
    #expect(gesture.stagedIDs.contains(1))
    gesture.cancel()
    #expect(gesture.stagedIDs.isEmpty)
    #expect(doc.state.strokes.count == 1)
}

@MainActor
@Test func eraserGestureWiderWidthLevelStagesMoreStrokes() {
    let (doc, editor) = makeDocWithStrokes([
        (1, .init(x: 0, y: 0)),
        (2, .init(x: 6, y: 0)),
    ])
    let narrow = EraserGesture()
    editor.selectWidth(0)
    narrow.begin(at: .init(x: 0, y: 0), document: doc, editor: editor)
    let narrowCount = narrow.stagedIDs.count

    let wide = EraserGesture()
    editor.selectWidth(2)
    wide.begin(at: .init(x: 0, y: 0), document: doc, editor: editor)
    #expect(wide.stagedIDs.count >= narrowCount)
}
