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

@Test func decodeBestEffortSubstitutesDefaultsForNonFiniteCamera() throws {
    let archive = PigmentArchive(
        strokes: [],
        camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0),
        undoCommands: []
    )
    var data = try PigmentFormat.encode(archive)
    // Header is 16 bytes. Camera starts at offset 16. Corrupt the zoom field
    // (offset 16 + 16 = 32, 8 bytes for Float64) to NaN bits.
    let zoomOffset = 16 + 16
    let nanBits: UInt64 = 0x7FF8_0000_0000_0001
    var nanLE = nanBits.littleEndian
    let nanBytes = withUnsafeBytes(of: &nanLE) { Data($0) }
    data.replaceSubrange(zoomOffset..<(zoomOffset + 8), with: nanBytes)
    let decoded = try PigmentFormat.decodeBestEffort(data)
    #expect(decoded.camera.zoom == 1.0)
}

@Test func decodeBestEffortKeepsValidStrokesBeforeCorruption() throws {
    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 1, y: 1, t: 0, v: 0)])
    let s2 = Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [.init(x: 2, y: 2, t: 0, v: 0)])
    let archive = PigmentArchive(
        strokes: [s1, s2],
        camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0),
        undoCommands: []
    )
    let original = try PigmentFormat.encode(archive)
    // Truncate to keep only the first stroke. Find a truncation point that's
    // mid-way through the second stroke. The first stroke's bytes are at
    // offset (16 header + 24 camera) = 40, plus stroke-header 8+1+1+2+4 = 16
    // = 56, plus 1 sample × 16 bytes = 72. So second stroke starts at 72.
    // Truncate at 72 + 4 (partial header of second stroke) = 76.
    let truncated = original.prefix(76)
    let decoded = try PigmentFormat.decodeBestEffort(truncated)
    #expect(decoded.strokes.count == 1)
    #expect(decoded.strokes.first?.id == 1)
}
