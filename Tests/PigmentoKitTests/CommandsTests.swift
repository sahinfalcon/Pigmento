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
