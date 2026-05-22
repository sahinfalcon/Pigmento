import Foundation

public struct ArchivedCamera: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var zoom: Double
    public init(x: Double, y: Double, zoom: Double) {
        self.x = x; self.y = y; self.zoom = zoom
    }
}

public enum ArchivedCommand: Equatable, Sendable {
    case addStroke(Stroke)
    case eraseStrokes([Stroke])
    case clear([Stroke])

    fileprivate var tag: UInt8 {
        switch self {
        case .addStroke:    return 0x01
        case .eraseStrokes: return 0x02
        case .clear:        return 0x03
        }
    }
}

public struct PigmentArchive: Equatable, Sendable {
    public var strokes: [Stroke]
    public var camera: ArchivedCamera
    public var undoCommands: [ArchivedCommand]

    public init(strokes: [Stroke], camera: ArchivedCamera, undoCommands: [ArchivedCommand]) {
        self.strokes = strokes
        self.camera = camera
        self.undoCommands = undoCommands
    }
}

public enum PigmentFormat {

    public static let magic: [UInt8] = [0x50, 0x49, 0x47, 0x4D]
    public static let version: UInt32 = 1

    public enum DecodeError: Error, Equatable {
        case truncated
        case badMagic
        case unsupportedVersion(UInt32)
        case unknownCommandTag(UInt8)
        case corruptUndoSection
        case invalidSample
    }

    public static func encode(_ archive: PigmentArchive) throws -> Data {
        var data = Data()
        data.append(contentsOf: magic)
        data.appendLE(UInt32(version))
        data.appendLE(UInt32(archive.strokes.count))
        data.appendLE(UInt32(0))
        data.appendLE(archive.camera.x)
        data.appendLE(archive.camera.y)
        data.appendLE(archive.camera.zoom)
        for stroke in archive.strokes {
            appendStroke(stroke, to: &data)
        }
        data.appendLE(UInt32(archive.undoCommands.count))
        for command in archive.undoCommands {
            appendCommand(command, to: &data)
        }
        return data
    }

    public static func decode(_ data: Data) throws -> PigmentArchive {
        var cursor = Cursor(data: data)
        return try decodeHeaderAndBody(&cursor)
    }

    public static func decodeBestEffort(_ data: Data) throws -> PigmentArchive {
        var cursor = Cursor(data: data)

        // Header — must be valid; otherwise the file is unrecoverable.
        let m = try cursor.readBytes(count: 4)
        guard m == magic else { throw DecodeError.badMagic }
        let ver: UInt32 = try cursor.readLE()
        guard ver == version else { throw DecodeError.unsupportedVersion(ver) }
        let strokeCount: UInt32 = try cursor.readLE()
        _ = try cursor.readLE() as UInt32

        // Camera — fall back to defaults on non-finite values.
        let cx: Double = (try? cursor.readLE()) ?? 0
        let cy: Double = (try? cursor.readLE()) ?? 0
        let cz: Double = (try? cursor.readLE()) ?? 1.0
        let camera = ArchivedCamera(
            x: cx.isFinite ? cx : 0,
            y: cy.isFinite ? cy : 0,
            zoom: (cz.isFinite && cz > 0) ? cz : 1.0
        )

        // Strokes — stop at first corrupt stroke; keep what was decoded.
        var strokes: [Stroke] = []
        for _ in 0..<strokeCount {
            let checkpoint = cursor.offset
            do {
                strokes.append(try readStroke(&cursor))
            } catch {
                cursor.offset = checkpoint
                // Can't safely resync past a partial stroke; stop here.
                return PigmentArchive(strokes: strokes, camera: camera, undoCommands: [])
            }
        }

        // Undo commands — stop at first corrupt command; keep what was decoded.
        var commands: [ArchivedCommand] = []
        if let cmdCount: UInt32 = try? cursor.readLE() {
            for _ in 0..<cmdCount {
                let checkpoint = cursor.offset
                do {
                    commands.append(try readCommand(&cursor))
                } catch {
                    cursor.offset = checkpoint
                    break
                }
            }
        }

        return PigmentArchive(strokes: strokes, camera: camera, undoCommands: commands)
    }

    private static func decodeHeaderAndBody(_ cursor: inout Cursor) throws -> PigmentArchive {
        let m = try cursor.readBytes(count: 4)
        guard m == magic else { throw DecodeError.badMagic }
        let ver: UInt32 = try cursor.readLE()
        guard ver == version else { throw DecodeError.unsupportedVersion(ver) }
        let strokeCount: UInt32 = try cursor.readLE()
        let _reserved: UInt32 = try cursor.readLE()

        let cx: Double = try cursor.readLE()
        let cy: Double = try cursor.readLE()
        let cz: Double = try cursor.readLE()

        var strokes: [Stroke] = []
        for _ in 0..<strokeCount {
            strokes.append(try readStroke(&cursor))
        }

        var commands: [ArchivedCommand] = []
        do {
            let cmdCount: UInt32 = try cursor.readLE()
            for _ in 0..<cmdCount {
                commands.append(try readCommand(&cursor))
            }
        } catch {
            throw DecodeError.corruptUndoSection
        }

        _ = _reserved
        return PigmentArchive(
            strokes: strokes,
            camera: ArchivedCamera(x: cx, y: cy, zoom: cz),
            undoCommands: commands
        )
    }

    private static func appendStroke(_ stroke: Stroke, to data: inout Data) {
        data.appendLE(stroke.id)
        data.append(stroke.colorIndex)
        data.append(stroke.widthLevel)
        data.appendLE(UInt16(0))
        data.appendLE(UInt32(stroke.samples.count))
        for s in stroke.samples {
            data.appendLE(s.x)
            data.appendLE(s.y)
            data.appendLE(s.t)
            data.appendLE(s.v)
        }
    }

    private static func readStroke(_ cursor: inout Cursor) throws -> Stroke {
        let id: UInt64 = try cursor.readLE()
        let colorIndex = try cursor.readByte()
        let widthLevel = try cursor.readByte()
        _ = try cursor.readLE() as UInt16
        let count: UInt32 = try cursor.readLE()
        var samples: [StrokeSample] = []
        for _ in 0..<count {
            let x: Float = try cursor.readLE()
            let y: Float = try cursor.readLE()
            let t: Float = try cursor.readLE()
            let v: Float = try cursor.readLE()
            guard x.isFinite, y.isFinite, t.isFinite, v.isFinite else {
                throw DecodeError.invalidSample
            }
            samples.append(StrokeSample(x: x, y: y, t: t, v: v))
        }
        return Stroke(id: id, colorIndex: colorIndex, widthLevel: widthLevel, samples: samples)
    }

    private static func appendCommand(_ command: ArchivedCommand, to data: inout Data) {
        data.append(command.tag)
        switch command {
        case .addStroke(let stroke):
            appendStroke(stroke, to: &data)
        case .eraseStrokes(let strokes):
            data.appendLE(UInt32(strokes.count))
            for s in strokes { appendStroke(s, to: &data) }
        case .clear(let strokes):
            data.appendLE(UInt32(strokes.count))
            for s in strokes { appendStroke(s, to: &data) }
        }
    }

    private static func readCommand(_ cursor: inout Cursor) throws -> ArchivedCommand {
        let tag = try cursor.readByte()
        switch tag {
        case 0x01:
            return .addStroke(try readStroke(&cursor))
        case 0x02:
            let n: UInt32 = try cursor.readLE()
            var arr: [Stroke] = []
            for _ in 0..<n { arr.append(try readStroke(&cursor)) }
            return .eraseStrokes(arr)
        case 0x03:
            let n: UInt32 = try cursor.readLE()
            var arr: [Stroke] = []
            for _ in 0..<n { arr.append(try readStroke(&cursor)) }
            return .clear(arr)
        default:
            throw DecodeError.unknownCommandTag(tag)
        }
    }
}

private struct Cursor {
    let data: Data
    var offset: Int = 0

    init(data: Data) { self.data = data }

    mutating func readBytes(count: Int) throws -> [UInt8] {
        guard offset + count <= data.count else { throw PigmentFormat.DecodeError.truncated }
        let slice = Array(data[(data.startIndex + offset)..<(data.startIndex + offset + count)])
        offset += count
        return slice
    }

    mutating func readByte() throws -> UInt8 {
        guard offset < data.count else { throw PigmentFormat.DecodeError.truncated }
        let b = data[data.startIndex + offset]
        offset += 1
        return b
    }

    mutating func readLE<T: FixedWidthInteger>() throws -> T {
        let size = MemoryLayout<T>.size
        guard offset + size <= data.count else { throw PigmentFormat.DecodeError.truncated }
        var value: T = 0
        withUnsafeMutableBytes(of: &value) { dst in
            data.copyBytes(to: dst, from: (data.startIndex + offset)..<(data.startIndex + offset + size))
        }
        offset += size
        return T(littleEndian: value)
    }

    mutating func readLE() throws -> Float {
        let bits: UInt32 = try readLE()
        return Float(bitPattern: bits)
    }

    mutating func readLE() throws -> Double {
        let bits: UInt64 = try readLE()
        return Double(bitPattern: bits)
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { append(contentsOf: $0) }
    }
    mutating func appendLE(_ value: Float) {
        appendLE(value.bitPattern)
    }
    mutating func appendLE(_ value: Double) {
        appendLE(value.bitPattern)
    }
}
