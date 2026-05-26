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

@MainActor
@Test func autosaverDebouncedWriteHitsDiskFromBackgroundQueue() async throws {
    // Regression: under Swift 6 strict concurrency, the background-queue work
    // item must not capture `self` (a @MainActor type). If it does, the runtime
    // actor-isolation check trips and aborts when the debounced write fires.
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let store = ScratchpadStore(directory: dir)
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let saver = Autosaver(document: doc, store: store, debounceInterval: 0.01)
    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)]))

    // Poll for the write to land on disk. The debounce is 10 ms; allow 2 s slack
    // for slow CI before failing.
    let path = store.fileURL.path
    var attempts = 0
    while !FileManager.default.fileExists(atPath: path) && attempts < 200 {
        try await Task.sleep(nanoseconds: 10_000_000)
        attempts += 1
    }
    #expect(FileManager.default.fileExists(atPath: path), "Autosaver should have written to disk via the background queue")
    let loaded = try store.read()
    #expect(loaded.strokes.count == 1)
    _ = saver  // keep saver alive until the write fires
}
