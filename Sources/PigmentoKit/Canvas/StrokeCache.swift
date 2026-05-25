import Foundation
import Metal
import simd

public final class StrokeCache {
    public struct Entry {
        public let buffer: MTLBuffer
        public let vertexCount: Int
        public let primitiveType: MTLPrimitiveType
    }

    public let renderDevice: RenderDevice
    private var entries: [StrokeID: Entry] = [:]

    public init(renderDevice: RenderDevice) {
        self.renderDevice = renderDevice
    }

    public var count: Int { entries.count }

    public func containsBuffer(forID id: StrokeID) -> Bool {
        entries[id] != nil
    }

    public func entry(for stroke: Stroke) -> Entry {
        if let existing = entries[stroke.id] { return existing }
        let new = tessellate(stroke)
        entries[stroke.id] = new
        return new
    }

    public func buffer(for stroke: Stroke) -> MTLBuffer {
        entry(for: stroke).buffer
    }

    public func evict(id: StrokeID) {
        entries.removeValue(forKey: id)
    }

    public func reconcile<S: Sequence>(activeIDs: S) where S.Element == StrokeID {
        let active = Set(activeIDs)
        for id in entries.keys where !active.contains(id) {
            entries.removeValue(forKey: id)
        }
    }

    private func tessellate(_ stroke: Stroke) -> Entry {
        let outline = PerfectFreehand.outline(samples: stroke.samples, options: outlineOptions(for: stroke))
        let color = CanvasRenderer.color(forColorIndex: stroke.colorIndex)
        let vertices = StrokeTessellator.tessellate(outline: outline, color: color)
        let primitiveType: MTLPrimitiveType
        switch outline {
        case .ribbon: primitiveType = .triangleStrip
        case .dot:    primitiveType = .triangle
        case .empty:  primitiveType = .triangleStrip
        }
        let byteLength = max(1, vertices.count * MemoryLayout<StrokeVertex>.stride)
        let buffer = renderDevice.device.makeBuffer(length: byteLength, options: .storageModeShared)!
        vertices.withUnsafeBytes { src in
            memcpy(buffer.contents(), src.baseAddress!, src.count)
        }
        return Entry(buffer: buffer, vertexCount: vertices.count, primitiveType: primitiveType)
    }

    private func outlineOptions(for stroke: Stroke) -> PerfectFreehand.Options {
        var opts = PerfectFreehand.Options.defaultPen
        opts.size = Stroke.radius(forWidthLevel: stroke.widthLevel)
        return opts
    }
}
