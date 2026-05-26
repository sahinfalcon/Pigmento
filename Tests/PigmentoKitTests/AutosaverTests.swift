import Testing
import Foundation
@testable import PigmentoKit

@MainActor
private func makeTempDir() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pigmento-autosaver-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

@MainActor
@Test func documentDidChangeFiresOnAddStroke() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    var fired = 0
    doc.didChange = { fired += 1 }
    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)]))
    #expect(fired == 1)
}

@MainActor
@Test func documentDidChangeFiresOnUndoAndRedo() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)]))
    var fired = 0
    doc.didChange = { fired += 1 }
    doc.undo()
    #expect(fired == 1)
    doc.redo()
    #expect(fired == 2)
}

@MainActor
@Test func autosaverFlushWritesImmediately() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let store = ScratchpadStore(directory: dir)
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let saver = Autosaver(document: doc, store: store)
    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)]))
    saver.flush()
    let loaded = try store.read()
    #expect(loaded.strokes.count == 1)
    #expect(loaded.strokes.first?.id == 1)
}

@MainActor
@Test func autosaverAttachInstallsDidChangeCallback() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let store = ScratchpadStore(directory: dir)
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    _ = Autosaver(document: doc, store: store)
    #expect(doc.didChange != nil)
}
