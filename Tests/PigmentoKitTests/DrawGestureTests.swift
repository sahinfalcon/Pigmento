import Testing
@testable import PigmentoKit

@MainActor
private func makeDocumentAndEditor() -> (Document, EditorState) {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    return (doc, editor)
}

@MainActor
@Test func drawGestureBeginAllocatesStrokeIDAndStartsBuilder() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    let initialID = doc.state.nextID
    gesture.begin(at: .init(x: 10, y: 20), time: 0, document: doc, editor: editor)
    #expect(gesture.isActive)
    #expect(gesture.activeStrokeID == initialID)
    #expect(doc.state.nextID == initialID + 1)
}

@MainActor
@Test func drawGestureLiveStrokeReflectsAppendedSamples() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    gesture.begin(at: .init(x: 0, y: 0), time: 0, document: doc, editor: editor)
    gesture.append(at: .init(x: 10, y: 0), time: 0.01)
    gesture.append(at: .init(x: 20, y: 0), time: 0.02)
    guard let live = gesture.liveStroke() else {
        Issue.record("liveStroke returned nil while gesture was active")
        return
    }
    #expect(live.samples.count == 3)
}

@MainActor
@Test func drawGestureLiveStrokeNilWhenInactive() {
    let gesture = DrawGesture()
    #expect(gesture.liveStroke() == nil)
}

@MainActor
@Test func drawGestureEndCommitsToDocument() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    gesture.begin(at: .init(x: 0, y: 0), time: 0, document: doc, editor: editor)
    gesture.append(at: .init(x: 10, y: 0), time: 0.01)
    let committed = gesture.end(document: doc, editor: editor)
    #expect(committed != nil)
    #expect(doc.state.strokes.count == 1)
    #expect(doc.state.strokes.first?.id == committed?.id)
    #expect(!gesture.isActive)
    #expect(gesture.liveStroke() == nil)
}

@MainActor
@Test func drawGestureCommittedStrokeUsesEditorColorAndWidth() {
    let (doc, editor) = makeDocumentAndEditor()
    editor.selectColor(3)
    editor.selectWidth(2)
    let gesture = DrawGesture()
    gesture.begin(at: .init(x: 0, y: 0), time: 0, document: doc, editor: editor)
    gesture.append(at: .init(x: 10, y: 0), time: 0.01)
    let committed = gesture.end(document: doc, editor: editor)
    #expect(committed?.colorIndex == 3)
    #expect(committed?.widthLevel == 2)
}

@MainActor
@Test func drawGestureCancelDoesNotCommit() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    gesture.begin(at: .init(x: 0, y: 0), time: 0, document: doc, editor: editor)
    gesture.append(at: .init(x: 10, y: 0), time: 0.01)
    gesture.cancel()
    #expect(doc.state.strokes.isEmpty)
    #expect(!gesture.isActive)
}

@MainActor
@Test func drawGestureEndWithoutBeginIsNoOp() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    let result = gesture.end(document: doc, editor: editor)
    #expect(result == nil)
    #expect(doc.state.strokes.isEmpty)
}

@MainActor
@Test func drawGestureSecondBeginAfterUncommittedFirstReplaces() {
    let (doc, editor) = makeDocumentAndEditor()
    let gesture = DrawGesture()
    gesture.begin(at: .init(x: 0, y: 0), time: 0, document: doc, editor: editor)
    gesture.append(at: .init(x: 10, y: 0), time: 0.01)
    gesture.begin(at: .init(x: 100, y: 100), time: 1, document: doc, editor: editor)
    let live = gesture.liveStroke()
    #expect(live?.samples.count == 1)
    #expect(live?.samples.first?.x == 100)
}
