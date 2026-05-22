import Testing
@testable import PigmentoKit

private func makeStroke(id: StrokeID) -> Stroke {
    Stroke(id: id, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)])
}

@Test func undoStackStartsEmpty() {
    let stack = UndoStack(capacity: 1000)
    #expect(stack.canUndo == false)
    #expect(stack.canRedo == false)
    #expect(stack.count == 0)
}

@Test func undoStackPushApplies() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.push(AddStroke(stroke: makeStroke(id: 1)), state: &state)
    #expect(state.strokes.count == 1)
    #expect(stack.canUndo)
    #expect(stack.canRedo == false)
}

@Test func undoStackUndoReverts() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.push(AddStroke(stroke: makeStroke(id: 1)), state: &state)
    stack.undo(state: &state)
    #expect(state.strokes.isEmpty)
    #expect(stack.canUndo == false)
    #expect(stack.canRedo)
}

@Test func undoStackRedoReApplies() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.push(AddStroke(stroke: makeStroke(id: 1)), state: &state)
    stack.undo(state: &state)
    stack.redo(state: &state)
    #expect(state.strokes.count == 1)
    #expect(stack.canRedo == false)
}

@Test func undoStackPushAfterUndoClearsRedoBranch() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.push(AddStroke(stroke: makeStroke(id: 1)), state: &state)
    stack.push(AddStroke(stroke: makeStroke(id: 2)), state: &state)
    stack.undo(state: &state)
    stack.push(AddStroke(stroke: makeStroke(id: 3)), state: &state)
    #expect(stack.canRedo == false)
    #expect(state.strokes.map(\.id) == [1, 3])
}

@Test func undoStackUndoIsNoOpAtBottom() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.undo(state: &state)
    #expect(state.strokes.isEmpty)
    #expect(stack.canUndo == false)
}

@Test func undoStackRedoIsNoOpAtTop() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 1000)
    stack.push(AddStroke(stroke: makeStroke(id: 1)), state: &state)
    stack.redo(state: &state)
    #expect(state.strokes.count == 1)
}

@Test func undoStackHonoursCapacity() {
    var state = DocumentState(strokes: [], nextID: 1)
    var stack = UndoStack(capacity: 3)
    for i in 1...5 {
        stack.push(AddStroke(stroke: makeStroke(id: StrokeID(i))), state: &state)
    }
    #expect(stack.count == 3)
    #expect(state.strokes.map(\.id) == [1, 2, 3, 4, 5])
    stack.undo(state: &state)
    stack.undo(state: &state)
    stack.undo(state: &state)
    #expect(state.strokes.map(\.id) == [1, 2])
    #expect(stack.canUndo == false)
}
