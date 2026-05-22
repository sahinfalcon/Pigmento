import Testing
@testable import PigmentoKit

@Test func documentStartsEmpty() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    #expect(doc.state.strokes.isEmpty)
    #expect(doc.state.nextID == 1)
    #expect(doc.canUndo == false)
    #expect(doc.canRedo == false)
}

@Test func documentAddStrokeRoutesThroughUndoStackAndQuadtree() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 10, y: 10, t: 0, v: 0),
    ])
    doc.addStroke(stroke)
    #expect(doc.state.strokes.count == 1)
    #expect(doc.canUndo)
    #expect(doc.visibleStrokeIDs(in: CanvasRect(origin: .init(x: 0, y: 0), size: .init(x: 100, y: 100))) == [1])
}

@Test func documentEraseStrokesUpdatesIndexAndUndo() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 10, y: 10, t: 0, v: 0)])
    let s2 = Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [.init(x: 50, y: 50, t: 0, v: 0)])
    doc.addStroke(s1)
    doc.addStroke(s2)
    doc.eraseStrokes(ids: [1])
    #expect(doc.state.strokes.map(\.id) == [2])
    #expect(doc.visibleStrokeIDs(in: CanvasRect(origin: .init(x: 0, y: 0), size: .init(x: 20, y: 20))).isEmpty)
}

@Test func documentClearAndUndoRestoresStrokesAndQuadtree() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 10, y: 10, t: 0, v: 0)])
    doc.addStroke(s1)
    doc.clearCanvas()
    #expect(doc.state.strokes.isEmpty)
    doc.undo()
    #expect(doc.state.strokes.map(\.id) == [1])
    #expect(doc.visibleStrokeIDs(in: CanvasRect(origin: .init(x: 0, y: 0), size: .init(x: 20, y: 20))) == [1])
}

@Test func documentAssignsMonotonicallyIncreasingIDs() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let id1 = doc.allocateStrokeID()
    let stroke = Stroke(id: id1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)])
    doc.addStroke(stroke)
    let id2 = doc.allocateStrokeID()
    #expect(id2 > id1)
}

@Test func documentAllocateStrokeIDAdvancesEvenWithoutAddStroke() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let id1 = doc.allocateStrokeID()
    let id2 = doc.allocateStrokeID()
    #expect(id1 != id2)
    #expect(id2 > id1)
}

@Test func documentSnapshotIsSendableAndCapturesState() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 10, y: 10, t: 0, v: 0)])
    doc.addStroke(s1)
    let snap = doc.snapshot()
    #expect(snap.strokes.map(\.id) == [1])
    #expect(snap.camera.zoom == 1.0)
    // Confirm snapshot is decoupled from later document mutation.
    let s2 = Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [.init(x: 20, y: 20, t: 0, v: 0)])
    doc.addStroke(s2)
    #expect(snap.strokes.map(\.id) == [1])
}
