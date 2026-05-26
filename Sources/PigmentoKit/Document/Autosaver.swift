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
        // Snapshot the store reference and archive value locally so the work item
        // does NOT capture `self` (which is @MainActor — accessing it from the
        // background queue trips Swift 6's actor-isolation runtime check and
        // aborts the process).
        let storeRef = store
        let item = DispatchWorkItem {
            try? storeRef.writeSync(archive)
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
