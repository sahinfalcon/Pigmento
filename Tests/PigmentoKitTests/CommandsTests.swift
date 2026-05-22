import Testing
@testable import PigmentoKit

private func sampleStroke(id: StrokeID = 1) -> Stroke {
    Stroke(id: id, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 10, y: 10, t: 16, v: 0.5),
    ])
}

@Test func addStrokeAppliesByAppending() {
    var state = DocumentState(strokes: [], nextID: 1)
    let cmd = AddStroke(stroke: sampleStroke(id: 1))
    cmd.apply(to: &state)
    #expect(state.strokes.count == 1)
    #expect(state.strokes.first?.id == 1)
}

@Test func addStrokeRevertsByRemoving() {
    var state = DocumentState(strokes: [], nextID: 1)
    let cmd = AddStroke(stroke: sampleStroke(id: 1))
    cmd.apply(to: &state)
    cmd.revert(from: &state)
    #expect(state.strokes.isEmpty)
}

@Test func addStrokeIsIdempotentlyReversible() {
    var state = DocumentState(strokes: [], nextID: 1)
    let cmd = AddStroke(stroke: sampleStroke(id: 1))
    cmd.apply(to: &state)
    cmd.revert(from: &state)
    cmd.apply(to: &state)
    #expect(state.strokes.count == 1)
    #expect(state.strokes.first?.id == 1)
}

@Test func eraseStrokesRemovesByID() {
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    let s3 = sampleStroke(id: 3)
    var state = DocumentState(strokes: [s1, s2, s3], nextID: 4)
    let cmd = EraseStrokes(removed: [s1, s3])
    cmd.apply(to: &state)
    #expect(state.strokes.map(\.id) == [2])
}

@Test func eraseStrokesRevertRestoresOrder() {
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    let s3 = sampleStroke(id: 3)
    let original = [s1, s2, s3]
    var state = DocumentState(strokes: original, nextID: 4)
    let cmd = EraseStrokes(removed: [s1, s3])
    cmd.apply(to: &state)
    cmd.revert(from: &state)
    #expect(state.strokes == original)
}

@Test func eraseStrokesRevertRestoresMiddleStrokesInOriginalPosition() {
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    let s3 = sampleStroke(id: 3)
    let s4 = sampleStroke(id: 4)
    var state = DocumentState(strokes: [s1, s2, s3, s4], nextID: 5)
    let cmd = EraseStrokes(removed: [s2, s3])
    cmd.apply(to: &state)
    #expect(state.strokes.map(\.id) == [1, 4])
    cmd.revert(from: &state)
    #expect(state.strokes.map(\.id) == [1, 2, 3, 4])
}

@Test func clearRemovesAllStrokes() {
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    var state = DocumentState(strokes: [s1, s2], nextID: 3)
    let cmd = Clear(removed: [s1, s2])
    cmd.apply(to: &state)
    #expect(state.strokes.isEmpty)
}

@Test func clearRevertRestoresAllStrokes() {
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    let s3 = sampleStroke(id: 3)
    let original = [s1, s2, s3]
    var state = DocumentState(strokes: original, nextID: 4)
    let cmd = Clear(removed: original)
    cmd.apply(to: &state)
    cmd.revert(from: &state)
    #expect(state.strokes == original)
}

@Test func clearOnEmptyStateIsANoOp() {
    var state = DocumentState(strokes: [], nextID: 1)
    let cmd = Clear(removed: [])
    cmd.apply(to: &state)
    #expect(state.strokes.isEmpty)
    cmd.revert(from: &state)
    #expect(state.strokes.isEmpty)
}
