import Foundation

public final class ScratchpadStore {
    public let directory: URL
    public let filename: String

    public init(directory: URL, filename: String = "scratchpad.pigment") {
        self.directory = directory
        self.filename = filename
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    public var fileURL: URL {
        directory.appendingPathComponent(filename)
    }

    public func writeSync(_ archive: PigmentArchive) throws {
        let data = try PigmentFormat.encode(archive)
        let tempURL = directory.appendingPathComponent("\(filename).tmp-\(UUID().uuidString)")
        do {
            try data.write(to: tempURL, options: .atomic)
            _ = try FileManager.default.replaceItemAt(fileURL, withItemAt: tempURL)
        } catch {
            try? FileManager.default.removeItem(at: tempURL)
            throw error
        }
    }

    public func read() throws -> PigmentArchive {
        let url = fileURL
        guard FileManager.default.fileExists(atPath: url.path) else {
            return PigmentArchive(strokes: [], camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0), undoCommands: [])
        }
        let data = try Data(contentsOf: url)
        do {
            return try PigmentFormat.decodeBestEffort(data)
        } catch {
            try archiveCorrupt(url: url)
            return PigmentArchive(strokes: [], camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0), undoCommands: [])
        }
    }

    private func archiveCorrupt(url: URL) throws {
        let timestamp = Int(Date().timeIntervalSince1970)
        let corruptURL = directory.appendingPathComponent("\(filename).corrupt-\(timestamp)")
        _ = try FileManager.default.replaceItemAt(corruptURL, withItemAt: url)
    }
}
