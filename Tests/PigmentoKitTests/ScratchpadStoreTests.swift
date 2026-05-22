import Testing
import Foundation
@testable import PigmentoKit

private func makeTempDir() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pigmento-tests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

@Test func scratchpadStoreWritesAndReadsRoundTrip() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }

    let store = ScratchpadStore(directory: dir)
    let stroke = Stroke(id: 7, colorIndex: 2, widthLevel: 1, samples: [.init(x: 1, y: 1, t: 0, v: 0)])
    let archive = PigmentArchive(
        strokes: [stroke],
        camera: ArchivedCamera(x: 10, y: 20, zoom: 1.5),
        undoCommands: []
    )
    try store.writeSync(archive)
    let loaded = try store.read()
    #expect(loaded == archive)
}

@Test func scratchpadStoreReturnsEmptyIfNoFileYet() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }

    let store = ScratchpadStore(directory: dir)
    let archive = try store.read()
    #expect(archive.strokes.isEmpty)
    #expect(archive.undoCommands.isEmpty)
    #expect(archive.camera == ArchivedCamera(x: 0, y: 0, zoom: 1.0))
}

@Test func scratchpadStoreArchivesCorruptFileAndStartsBlank() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }

    let store = ScratchpadStore(directory: dir)
    let scratchPath = dir.appendingPathComponent("scratchpad.pigment")
    try Data([0xDE, 0xAD, 0xBE, 0xEF, 0x00, 0x00, 0x00, 0x00]).write(to: scratchPath)

    let archive = try store.read()
    #expect(archive.strokes.isEmpty)

    let entries = try FileManager.default.contentsOfDirectory(atPath: dir.path)
    let archived = entries.first { $0.hasPrefix("scratchpad.pigment.corrupt-") }
    #expect(archived != nil)
    #expect(!entries.contains("scratchpad.pigment"))
}

@Test func scratchpadStoreWritesAtomically() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }

    let store = ScratchpadStore(directory: dir)
    let archive = PigmentArchive(strokes: [], camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0), undoCommands: [])
    try store.writeSync(archive)
    let entries = try FileManager.default.contentsOfDirectory(atPath: dir.path)
    let temps = entries.filter { $0.hasPrefix("scratchpad.pigment.tmp") }
    #expect(temps.isEmpty)
}
