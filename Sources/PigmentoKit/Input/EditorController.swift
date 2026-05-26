import Foundation
import AppKit
import CoreGraphics

@MainActor
public final class EditorController {
    public let document: Document
    public let editor: EditorState
    public let store: ScratchpadStore
    public let autosaver: Autosaver

    public weak var view: CanvasView?

    private let drawGesture = DrawGesture()
    private let eraserGesture = EraserGesture()

    public init(document: Document, editor: EditorState, store: ScratchpadStore) {
        self.document = document
        self.editor = editor
        self.store = store
        self.autosaver = Autosaver(document: document, store: store)
    }

    // MARK: - Mouse

    public func handleMouseDown(viewPoint: CGPoint, time: Double, modifiers: NSEvent.ModifierFlags) {
        let canvas = unproject(viewPoint)
        switch editor.tool {
        case .pen:
            drawGesture.begin(at: canvas, time: time, document: document, editor: editor)
            view?.setInProgressStroke(drawGesture.liveStroke())
        case .eraser:
            eraserGesture.begin(at: canvas, document: document, editor: editor)
        case .hand:
            break
        }
    }

    public func handleMouseDragged(viewPoint: CGPoint, time: Double, modifiers: NSEvent.ModifierFlags) {
        let canvas = unproject(viewPoint)
        switch editor.tool {
        case .pen:
            drawGesture.append(at: canvas, time: time)
            view?.setInProgressStroke(drawGesture.liveStroke())
        case .eraser:
            eraserGesture.append(at: canvas, document: document, editor: editor)
        case .hand:
            break
        }
    }

    public func handleMouseUp(viewPoint: CGPoint, time: Double, modifiers: NSEvent.ModifierFlags) {
        let canvas = unproject(viewPoint)
        switch editor.tool {
        case .pen:
            drawGesture.append(at: canvas, time: time)
            _ = drawGesture.end(document: document, editor: editor)
            view?.setInProgressStroke(nil)
        case .eraser:
            eraserGesture.append(at: canvas, document: document, editor: editor)
            _ = eraserGesture.end(document: document)
        case .hand:
            break
        }
    }

    // MARK: - Scroll & magnify

    public func handleScrollWheel(delta: CGVector, atViewPoint viewPoint: CGPoint, modifiers: NSEvent.ModifierFlags) {
        if modifiers.contains(.command) {
            let factor = 1.0 + Double(delta.dy) / 100.0
            PanZoomGesture.zoom(camera: &document.camera, factor: factor,
                                anchorScreenPoint: .init(x: Double(viewPoint.x), y: Double(viewPoint.y)))
        } else {
            PanZoomGesture.pan(camera: &document.camera, byScreenDelta: delta)
        }
    }

    public func handleMagnify(factor: Double, atViewPoint viewPoint: CGPoint) {
        PanZoomGesture.zoom(camera: &document.camera, factor: factor,
                            anchorScreenPoint: .init(x: Double(viewPoint.x), y: Double(viewPoint.y)))
    }

    // MARK: - Key commands

    public func handleKeyCommand(_ command: KeyCommand) {
        switch command {
        case .selectColor(let i):    editor.selectColor(i)
        case .incrementWidth:        editor.incrementWidth()
        case .decrementWidth:        editor.decrementWidth()
        case .toggleEraser:          editor.toggleEraser()
        case .selectPen:             editor.setTool(.pen)
        case .undo:                  document.undo()
        case .redo:                  document.redo()
        case .clearCanvas:           document.clearCanvas()
        case .zoomIn:
            PanZoomGesture.zoom(camera: &document.camera, factor: 1.25,
                                anchorScreenPoint: .init(x: document.camera.viewportSize.width / 2,
                                                         y: document.camera.viewportSize.height / 2))
        case .zoomOut:
            PanZoomGesture.zoom(camera: &document.camera, factor: 0.8,
                                anchorScreenPoint: .init(x: document.camera.viewportSize.width / 2,
                                                         y: document.camera.viewportSize.height / 2))
        case .zoomToFit:
            if let bbox = document.contentBoundingBox() {
                document.camera.zoomToFit(bbox)
            }
        case .resetZoom:
            document.camera = ViewportCamera(
                origin: .init(x: 0, y: 0),
                zoom: 1.0,
                viewportSize: document.camera.viewportSize
            )
        }
    }

    private func unproject(_ viewPoint: CGPoint) -> CanvasPoint {
        document.camera.unproject(.init(x: Double(viewPoint.x), y: Double(viewPoint.y)))
    }
}
