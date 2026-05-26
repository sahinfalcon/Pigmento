import Testing
import Foundation
import AppKit
@testable import PigmentoKit

@MainActor
private func makeTempStore() throws -> ScratchpadStore {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pigmento-ctrl-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return ScratchpadStore(directory: dir)
}

@MainActor
@Test func editorControllerInstantiates() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    _ = EditorController(document: doc, editor: editor, store: store)
}

@MainActor
@Test func editorControllerMouseDownAndUpInPenModeCommitsStroke() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    controller.handleMouseDown(viewPoint: .init(x: 400, y: 300), time: 0, modifiers: [])
    controller.handleMouseDragged(viewPoint: .init(x: 410, y: 305), time: 0.01, modifiers: [])
    controller.handleMouseUp(viewPoint: .init(x: 420, y: 310), time: 0.02, modifiers: [])

    #expect(doc.state.strokes.count == 1)
}

@MainActor
@Test func editorControllerMouseDownInEraserModeRemovesStrokeUnderCursor() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 400, y: 300, t: 0, v: 0),
    ])
    doc.addStroke(stroke)

    editor.toggleEraser()
    controller.handleMouseDown(viewPoint: .init(x: 400, y: 300), time: 0, modifiers: [])
    controller.handleMouseUp(viewPoint: .init(x: 400, y: 300), time: 0.01, modifiers: [])

    #expect(doc.state.strokes.isEmpty)
}

@MainActor
@Test func editorControllerScrollWheelPansCamera() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    let before = doc.camera.origin
    controller.handleScrollWheel(delta: CGVector(dx: 50, dy: 30), atViewPoint: .init(x: 400, y: 300), modifiers: [])
    #expect(doc.camera.origin != before)
}

@MainActor
@Test func editorControllerCommandScrollWheelZoomsCamera() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    let beforeZoom = doc.camera.zoom
    controller.handleScrollWheel(delta: CGVector(dx: 0, dy: 30), atViewPoint: .init(x: 400, y: 300), modifiers: .command)
    #expect(doc.camera.zoom != beforeZoom)
}

@MainActor
@Test func editorControllerHandleKeyCommandUndo() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)]))
    controller.handleKeyCommand(.undo)
    #expect(doc.state.strokes.isEmpty)
    controller.handleKeyCommand(.redo)
    #expect(doc.state.strokes.count == 1)
}

@MainActor
@Test func editorControllerHandleKeyCommandSelectColor() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    controller.handleKeyCommand(.selectColor(5))
    #expect(editor.colorIndex == 5)
}

@MainActor
@Test func editorControllerHandleKeyCommandZoomToFit() throws {
    let store = try makeTempStore()
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let editor = EditorState()
    let controller = EditorController(document: doc, editor: editor, store: store)

    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 100, y: 100, t: 0, v: 0),
        .init(x: 200, y: 200, t: 0, v: 0),
    ]))
    let before = doc.camera.zoom
    controller.handleKeyCommand(.zoomToFit)
    #expect(doc.camera.zoom != before)
}
