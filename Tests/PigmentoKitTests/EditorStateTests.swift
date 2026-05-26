import Testing
@testable import PigmentoKit

@MainActor
@Test func editorStateDefaultsToLampblackPenAtMediumWidth() {
    let editor = EditorState()
    #expect(editor.tool == .pen)
    #expect(editor.colorIndex == 0)
    #expect(editor.widthLevel == 1)
}

@MainActor
@Test func editorStateSelectColorClampsToRange() {
    let editor = EditorState()
    editor.selectColor(5)
    #expect(editor.colorIndex == 5)
    editor.selectColor(99)
    #expect(editor.colorIndex == 7)
}

@MainActor
@Test func editorStateSelectWidthClampsToRange() {
    let editor = EditorState()
    editor.selectWidth(0)
    #expect(editor.widthLevel == 0)
    editor.selectWidth(2)
    #expect(editor.widthLevel == 2)
    editor.selectWidth(99)
    #expect(editor.widthLevel == 2)
}

@MainActor
@Test func editorStateIncrementAndDecrementWidth() {
    let editor = EditorState()
    editor.selectWidth(1)
    editor.decrementWidth()
    #expect(editor.widthLevel == 0)
    editor.decrementWidth()
    #expect(editor.widthLevel == 0)
    editor.incrementWidth()
    editor.incrementWidth()
    #expect(editor.widthLevel == 2)
    editor.incrementWidth()
    #expect(editor.widthLevel == 2)
}

@MainActor
@Test func editorStateToggleEraserSwapsBetweenPenAndEraser() {
    let editor = EditorState()
    editor.toggleEraser()
    #expect(editor.tool == .eraser)
    editor.toggleEraser()
    #expect(editor.tool == .pen)
}

@MainActor
@Test func editorStateSetToolPreservesPreviousToolForHand() {
    let editor = EditorState()
    editor.toggleEraser()
    editor.beginHandToolHold()
    #expect(editor.tool == .hand)
    editor.endHandToolHold()
    #expect(editor.tool == .eraser)
}

@MainActor
@Test func editorStateEndHandToolHoldIsNoOpIfNotInHandMode() {
    let editor = EditorState()
    editor.endHandToolHold()
    #expect(editor.tool == .pen)
}
