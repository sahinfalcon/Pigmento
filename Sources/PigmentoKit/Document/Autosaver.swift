import Foundation

@MainActor
public final class Autosaver {
    public let document: Document
    public let store: ScratchpadStore
    public let debounceInterval: TimeInterval

    private var pendingTask: Task<Void, Never>?

    public init(document: Document, store: ScratchpadStore, debounceInterval: TimeInterval = 0.5) {
        self.document = document
        self.store = store
        self.debounceInterval = debounceInterval
        document.didChange = { [weak self] in
            self?.scheduleDebouncedWrite()
        }
    }

    private func scheduleDebouncedWrite() {
        pendingTask?.cancel()
        let archive = currentArchive()
        let storeRef = store
        let interval = debounceInterval
        pendingTask = Task.detached(priority: .utility) {
            do {
                try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            try? storeRef.writeSync(archive)
        }
    }

    public func flush() {
        pendingTask?.cancel()
        pendingTask = nil
        let archive = currentArchive()
        try? store.writeSync(archive)
    }

    private func currentArchive() -> PigmentArchive {
        PigmentArchive(
            strokes: document.state.strokes,
            camera: ArchivedCamera(
                x: document.camera.origin.x,
                y: document.camera.origin.y,
                zoom: document.camera.zoom
            ),
            undoCommands: []
        )
    }
}
