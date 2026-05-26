import Foundation
import AppKit
import Metal
import QuartzCore

@MainActor
public final class CanvasView: NSView {
    public let renderDevice: RenderDevice
    public let renderer: CanvasRenderer
    public let metalLayer: CAMetalLayer

    private var document: Document?
    private var inProgressStroke: Stroke?
    private var clearColor: MTLClearColor = MTLClearColorMake(0.98, 0.97, 0.95, 1.0)

    public init(frame: NSRect, renderDevice: RenderDevice) {
        self.renderDevice = renderDevice
        self.renderer = CanvasRenderer(renderDevice: renderDevice)
        let layer = CAMetalLayer()
        layer.device = renderDevice.device
        layer.pixelFormat = .bgra8Unorm
        layer.framebufferOnly = true
        layer.contentsScale = NSScreen.main?.backingScaleFactor ?? 1.0
        self.metalLayer = layer
        super.init(frame: frame)
        self.wantsLayer = true
        self.layer = layer
        updateDrawableSize()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // AppKit defaults to a Y-up coordinate system (origin at bottom-left). Our
    // canvas math is Y-down (origin at top-left). Flipping the view aligns the
    // two so mouse coordinates feed straight into ViewportCamera.unproject.
    public override var isFlipped: Bool { true }

    public override func layout() {
        super.layout()
        updateDrawableSize()
        if let doc = document {
            doc.camera.viewportSize = ScreenSize(width: Double(bounds.width), height: Double(bounds.height))
        }
    }

    private func updateDrawableSize() {
        let scale = NSScreen.main?.backingScaleFactor ?? 1.0
        let w = max(1, Int(bounds.width  * scale))
        let h = max(1, Int(bounds.height * scale))
        metalLayer.drawableSize = CGSize(width: w, height: h)
        metalLayer.contentsScale = scale
    }

    public func setDocument(_ document: Document?) {
        self.document = document
        if let doc = document {
            doc.camera.viewportSize = ScreenSize(width: Double(bounds.width), height: Double(bounds.height))
        }
    }

    public func setInProgressStroke(_ stroke: Stroke?) {
        self.inProgressStroke = stroke
    }

    public func setBackgroundColor(_ color: MTLClearColor) {
        self.clearColor = color
    }

    public func drawOneFrame() {
        guard let drawable = metalLayer.nextDrawable() else { return }
        guard let document = document else { return }

        let rpd = MTLRenderPassDescriptor()
        rpd.colorAttachments[0].texture = drawable.texture
        rpd.colorAttachments[0].loadAction = .clear
        rpd.colorAttachments[0].storeAction = .store
        rpd.colorAttachments[0].clearColor = clearColor

        guard let cb = renderDevice.commandQueue.makeCommandBuffer() else { return }
        renderer.draw(
            snapshot: document.snapshot(),
            inProgress: inProgressStroke,
            into: rpd,
            commandBuffer: cb
        )
        cb.present(drawable)
        cb.commit()
    }

    private var displayLink: CADisplayLink?

    public var isRendering: Bool { displayLink != nil }

    public func startRenderLoop() {
        guard displayLink == nil, let screen = window?.screen ?? NSScreen.main else { return }
        let link = screen.displayLink(target: self, selector: #selector(handleDisplayLink(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    public func stopRenderLoop() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func handleDisplayLink(_ sender: CADisplayLink) {
        drawOneFrame()
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            stopRenderLoop()
        }
    }

    public weak var editorController: EditorController? {
        didSet {
            editorController?.view = self
        }
    }

    public override var acceptsFirstResponder: Bool { true }

    public override func mouseDown(with event: NSEvent) {
        guard let controller = editorController else { return }
        let p = convert(event.locationInWindow, from: nil)
        controller.handleMouseDown(viewPoint: p, time: event.timestamp, modifiers: event.modifierFlags)
    }

    public override func mouseDragged(with event: NSEvent) {
        guard let controller = editorController else { return }
        let p = convert(event.locationInWindow, from: nil)
        controller.handleMouseDragged(viewPoint: p, time: event.timestamp, modifiers: event.modifierFlags)
    }

    public override func mouseUp(with event: NSEvent) {
        guard let controller = editorController else { return }
        let p = convert(event.locationInWindow, from: nil)
        controller.handleMouseUp(viewPoint: p, time: event.timestamp, modifiers: event.modifierFlags)
    }

    public override func scrollWheel(with event: NSEvent) {
        guard let controller = editorController else { return }
        let p = convert(event.locationInWindow, from: nil)
        controller.handleScrollWheel(
            delta: CGVector(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY),
            atViewPoint: p,
            modifiers: event.modifierFlags
        )
    }

    public override func magnify(with event: NSEvent) {
        guard let controller = editorController else { return }
        let p = convert(event.locationInWindow, from: nil)
        controller.handleMagnify(factor: Double(1.0 + event.magnification), atViewPoint: p)
    }

    public override func keyDown(with event: NSEvent) {
        guard let controller = editorController, let chars = event.charactersIgnoringModifiers else {
            super.keyDown(with: event)
            return
        }
        if let command = KeyBindings.command(for: chars, modifiers: event.modifierFlags) {
            controller.handleKeyCommand(command)
        } else {
            super.keyDown(with: event)
        }
    }
}
