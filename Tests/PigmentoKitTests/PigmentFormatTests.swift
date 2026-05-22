import Testing
import Foundation
@testable import PigmentoKit

@Test func emptyDocumentRoundTrips() throws {
    let original = PigmentArchive(
        strokes: [],
        camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0),
        undoCommands: []
    )
    let data = try PigmentFormat.encode(original)
    let decoded = try PigmentFormat.decode(data)
    #expect(decoded == original)
}

@Test func singleStrokeRoundTrips() throws {
    let stroke = Stroke(id: 42, colorIndex: 3, widthLevel: 1, samples: [
        .init(x: 1.5,  y: 2.5,  t: 0,    v: 0.1),
        .init(x: 10.5, y: 20.5, t: 0.05, v: 0.8),
    ])
    let archive = PigmentArchive(
        strokes: [stroke],
        camera: ArchivedCamera(x: 100, y: 200, zoom: 2.0),
        undoCommands: []
    )
    let data = try PigmentFormat.encode(archive)
    let decoded = try PigmentFormat.decode(data)
    #expect(decoded == archive)
}

@Test func cameraIsPreserved() throws {
    let archive = PigmentArchive(
        strokes: [],
        camera: ArchivedCamera(x: -3.14159, y: 2.71828, zoom: 0.75),
        undoCommands: []
    )
    let data = try PigmentFormat.encode(archive)
    let decoded = try PigmentFormat.decode(data)
    #expect(decoded.camera == archive.camera)
}

@Test func undoCommandsRoundTrip() throws {
    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 1, y: 1, t: 0, v: 0)])
    let s2 = Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [.init(x: 2, y: 2, t: 0, v: 0)])
    let cmds: [ArchivedCommand] = [
        .addStroke(s1),
        .addStroke(s2),
        .eraseStrokes([s1]),
        .clear([s2]),
    ]
    let archive = PigmentArchive(
        strokes: [],
        camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0),
        undoCommands: cmds
    )
    let data = try PigmentFormat.encode(archive)
    let decoded = try PigmentFormat.decode(data)
    #expect(decoded.undoCommands == archive.undoCommands)
}

@Test func decodingBadMagicThrows() throws {
    var bad = Data([0x42, 0x41, 0x44, 0x21])
    bad.append(Data(count: 100))
    #expect(throws: PigmentFormat.DecodeError.self) {
        try PigmentFormat.decode(bad)
    }
}

@Test func decodingTruncatedThrows() throws {
    let archive = PigmentArchive(strokes: [], camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0), undoCommands: [])
    let data = try PigmentFormat.encode(archive)
    let truncated = data.prefix(8)
    #expect(throws: PigmentFormat.DecodeError.self) {
        try PigmentFormat.decode(truncated)
    }
}

@Test func undoSectionCorruptionStillReturnsStrokes() throws {
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 1, y: 1, t: 0, v: 0)])
    let archive = PigmentArchive(
        strokes: [stroke],
        camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0),
        undoCommands: [.addStroke(stroke)]
    )
    var data = try PigmentFormat.encode(archive)
    let lastWordOffset = data.count - 4
    data.replaceSubrange(lastWordOffset..<data.count, with: Data([0xFF, 0xFF, 0xFF, 0xFF]))
    let decoded = try PigmentFormat.decodeBestEffort(data)
    #expect(decoded.strokes.count == 1)
    #expect(decoded.undoCommands.isEmpty)
}
