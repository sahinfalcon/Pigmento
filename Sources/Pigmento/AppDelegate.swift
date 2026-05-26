import AppKit
import PigmentoKit

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var canvasView: CanvasView!
    private var document: Document!
    private var editor: EditorState!
    private var controller: EditorController!

    public func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let renderDevice = try RenderDevice.make()
            let store = makeScratchpadStore()

            let archive = (try? store.read()) ?? PigmentArchive(
                strokes: [], camera: ArchivedCamera(x: 0, y: 0, zoom: 1.0), undoCommands: []
            )
            let cameraOrigin = SIMD2<Double>(x: archive.camera.x, y: archive.camera.y)

            let frame = NSRect(x: 100, y: 100, width: 1200, height: 800)
            let initialState = DocumentState(
                strokes: archive.strokes,
                nextID: (archive.strokes.map(\.id).max() ?? 0) + 1
            )
            document = Document(
                viewportSize: .init(width: frame.size.width, height: frame.size.height),
                initialState: initialState,
                camera: ViewportCamera(origin: cameraOrigin, zoom: archive.camera.zoom,
                                       viewportSize: .init(width: frame.size.width, height: frame.size.height))
            )
            editor = EditorState()

            window = NSWindow(
                contentRect: frame,
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            window.title = "Pigmento"
            window.titlebarAppearsTransparent = false

            canvasView = CanvasView(frame: NSRect(origin: .zero, size: frame.size), renderDevice: renderDevice)
            canvasView.autoresizingMask = [.width, .height]
            canvasView.setDocument(document)
            window.contentView = canvasView
            window.makeFirstResponder(canvasView)

            controller = EditorController(document: document, editor: editor, store: store)
            canvasView.editorController = controller

            canvasView.startRenderLoop()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Pigmento could not start"
            alert.informativeText = String(describing: error)
            alert.alertStyle = .critical
            alert.runModal()
            NSApp.terminate(nil)
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        controller?.autosaver.flush()
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func makeScratchpadStore() -> ScratchpadStore {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Pigmento", isDirectory: true)
        return ScratchpadStore(directory: dir)
    }
}
