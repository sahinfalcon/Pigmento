import Foundation
import Dispatch

@MainActor
public final class Autosaver {
    public let document: Document
    public let store: ScratchpadStore
    public let debounceInterval: TimeInterval

    private let writeQueue: DispatchQueue
    private var pendingWorkItem: DispatchWorkItem?

    public init(document: Document, store: ScratchpadStore, debounceInterval: TimeInterval = 0.5) {
        self.document = document
        self.store = store
        self.debounceInterval = debounceInterval
        self.writeQueue = DispatchQueue(label: "app.pigmento.autosave", qos: .utility)
        document.didChange = { [weak self] in
            self?.scheduleDebouncedWrite()
        }
    }

    private func scheduleDebouncedWrite() {
        pendingWorkItem?.cancel()
        let archive = currentArchive()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            try? self.store.writeSync(archive)
        }
        pendingWorkItem = item
        writeQueue.asyncAfter(deadline: .now() + debounceInterval, execute: item)
    }

    public func flush() {
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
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
