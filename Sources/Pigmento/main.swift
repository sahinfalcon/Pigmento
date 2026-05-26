import AppKit
import PigmentoKit

@main
final class PigmentoPreviewApp: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var canvasView: CanvasView!
    private var document: Document!

    static func main() {
        let app = NSApplication.shared
        let delegate = PigmentoPreviewApp()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let frame = NSRect(x: 100, y: 100, width: 800, height: 600)
        window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Pigmento Preview"

        do {
            let renderDevice = try RenderDevice.make()
            canvasView = CanvasView(frame: NSRect(origin: .zero, size: frame.size), renderDevice: renderDevice)
            canvasView.autoresizingMask = [.width, .height]
            window.contentView = canvasView

            document = makeSampleDocument()
            canvasView.setDocument(document)
            canvasView.startRenderLoop()
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Pigmento Preview could not start"
            alert.informativeText = String(describing: error)
            alert.alertStyle = .critical
            alert.runModal()
            NSApp.terminate(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func makeSampleDocument() -> Document {
        let doc = Document(viewportSize: .init(width: 800, height: 600))
        let id1 = doc.allocateStrokeID()
        let id2 = doc.allocateStrokeID()
        let id3 = doc.allocateStrokeID()
        doc.addStroke(Stroke(id: id1, colorIndex: 0, widthLevel: 1, samples: [
            .init(x: -200, y: -100, t: 0,    v: 0),
            .init(x:  200, y: -100, t: 0.05, v: 0),
        ]))
        doc.addStroke(Stroke(id: id2, colorIndex: 1, widthLevel: 1, samples: [
            .init(x: -200, y:    0, t: 0,    v: 0),
            .init(x:  200, y:    0, t: 0.05, v: 0),
        ]))
        doc.addStroke(Stroke(id: id3, colorIndex: 6, widthLevel: 2, samples: [
            .init(x: -200, y:  100, t: 0,    v: 0),
            .init(x:  200, y:  100, t: 0.05, v: 0),
        ]))
        return doc
    }
}
