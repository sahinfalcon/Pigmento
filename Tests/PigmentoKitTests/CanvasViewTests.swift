import Testing
import AppKit
import Metal
@testable import PigmentoKit

@MainActor
@Test func canvasViewInstantiatesWithMetalLayer() throws {
    let renderDevice = try RenderDevice.make()
    let view = CanvasView(frame: NSRect(x: 0, y: 0, width: 256, height: 256), renderDevice: renderDevice)
    #expect(view.wantsLayer)
    #expect(view.layer is CAMetalLayer)
}

@MainActor
@Test func canvasViewMetalLayerUsesRenderDevice() throws {
    let renderDevice = try RenderDevice.make()
    let view = CanvasView(frame: NSRect(x: 0, y: 0, width: 256, height: 256), renderDevice: renderDevice)
    let metalLayer = view.layer as! CAMetalLayer
    #expect(metalLayer.device === renderDevice.device)
}

@MainActor
@Test func canvasViewSetDocumentDoesNotCrashWithoutWindow() throws {
    let renderDevice = try RenderDevice.make()
    let view = CanvasView(frame: NSRect(x: 0, y: 0, width: 256, height: 256), renderDevice: renderDevice)
    let doc = Document(viewportSize: .init(width: 256, height: 256))
    view.setDocument(doc)
    view.drawOneFrame()
}

@MainActor
@Test func canvasViewSetInProgressStrokeAcceptsAndClears() throws {
    let renderDevice = try RenderDevice.make()
    let view = CanvasView(frame: NSRect(x: 0, y: 0, width: 256, height: 256), renderDevice: renderDevice)
    let live = Stroke(id: 99, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)])
    view.setInProgressStroke(live)
    view.setInProgressStroke(nil)
}

@MainActor
@Test func canvasViewStartAndStopRenderLoopAreIdempotent() throws {
    let renderDevice = try RenderDevice.make()
    let view = CanvasView(frame: NSRect(x: 0, y: 0, width: 256, height: 256), renderDevice: renderDevice)
    #expect(view.isRendering == false)
    view.startRenderLoop()
    #expect(view.isRendering)
    view.startRenderLoop()
    #expect(view.isRendering)
    view.stopRenderLoop()
    #expect(view.isRendering == false)
    view.stopRenderLoop()
}
