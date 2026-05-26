import Foundation
import Metal
import simd

public final class CanvasRenderer {
    public let renderDevice: RenderDevice
    public let cache: StrokeCache

    public init(renderDevice: RenderDevice) {
        self.renderDevice = renderDevice
        self.cache = StrokeCache(renderDevice: renderDevice)
    }

    public func draw(
        snapshot: DocumentSnapshot,
        inProgress: Stroke? = nil,
        into renderPassDescriptor: MTLRenderPassDescriptor,
        commandBuffer: MTLCommandBuffer
    ) {
        cache.reconcile(activeIDs: snapshot.strokes.map(\.id))

        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }
        encoder.setRenderPipelineState(renderDevice.strokePipelineState)

        var uniforms = CameraUniforms(camera: snapshot.camera)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<CameraUniforms>.stride, index: 1)

        for stroke in snapshot.strokes {
            drawCachedStroke(stroke, encoder: encoder)
        }

        if let live = inProgress {
            drawLiveStroke(live, encoder: encoder)
        }

        encoder.endEncoding()
    }

    private func drawCachedStroke(_ stroke: Stroke, encoder: MTLRenderCommandEncoder) {
        let entry = cache.entry(for: stroke)
        guard entry.vertexCount > 0 else { return }
        encoder.setVertexBuffer(entry.buffer, offset: 0, index: 0)
        encoder.drawPrimitives(
            type: entry.primitiveType,
            vertexStart: 0,
            vertexCount: entry.vertexCount
        )
    }

    private func drawLiveStroke(_ stroke: Stroke, encoder: MTLRenderCommandEncoder) {
        let outline = PerfectFreehand.outline(samples: stroke.samples, options: outlineOptions(for: stroke))
        let color = Self.color(forColorIndex: stroke.colorIndex)
        let vertices = StrokeTessellator.tessellate(outline: outline, color: color)
        guard !vertices.isEmpty else { return }
        let byteLength = vertices.count * MemoryLayout<StrokeVertex>.stride
        // Metal's setVertexBytes is capped at 4 KB. Above that we must allocate an
        // MTLBuffer. A real mouse-drawn stroke easily produces >4 KB of vertices
        // (≈73 ribbon samples), so the cap is hit during normal drawing, not just
        // edge cases.
        if byteLength <= 4096 {
            vertices.withUnsafeBytes { ptr in
                encoder.setVertexBytes(ptr.baseAddress!, length: byteLength, index: 0)
            }
        } else {
            guard let buffer = renderDevice.device.makeBuffer(length: byteLength, options: .storageModeShared) else { return }
            vertices.withUnsafeBytes { src in
                memcpy(buffer.contents(), src.baseAddress!, src.count)
            }
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
        }
        switch outline {
        case .ribbon: encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: vertices.count)
        case .dot:    encoder.drawPrimitives(type: .triangle,      vertexStart: 0, vertexCount: vertices.count)
        case .empty:  break
        }
    }

    private func outlineOptions(for stroke: Stroke) -> PerfectFreehand.Options {
        var opts = PerfectFreehand.Options.defaultPen
        opts.size = Stroke.radius(forWidthLevel: stroke.widthLevel)
        return opts
    }

    public static func color(forColorIndex index: UInt8) -> SIMD4<Float> {
        let pigment = PigmentColor.resolve(index: index) ?? .lampblack
        return hexToFloat4(pigment.hex)
    }

    private static func hexToFloat4(_ hex: String) -> SIMD4<Float> {
        var s = hex
        if s.hasPrefix("#") { s.removeFirst() }
        var value: UInt32 = 0
        Scanner(string: s).scanHexInt32(&value)
        let r = Float((value >> 16) & 0xFF) / 255.0
        let g = Float((value >>  8) & 0xFF) / 255.0
        let b = Float( value        & 0xFF) / 255.0
        return SIMD4<Float>(r, g, b, 1.0)
    }
}
