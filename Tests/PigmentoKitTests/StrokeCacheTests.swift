import Testing
import Metal
import simd
@testable import PigmentoKit

private func sampleStroke(id: StrokeID = 1) -> Stroke {
    Stroke(id: id, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 10, y: 0, t: 0.01, v: 0),
    ])
}

@Test func strokeCacheReturnsSameBufferForSameStrokeID() throws {
    let renderDevice = try RenderDevice.make()
    let cache = StrokeCache(renderDevice: renderDevice)
    let stroke = sampleStroke(id: 42)
    let buf1 = cache.buffer(for: stroke)
    let buf2 = cache.buffer(for: stroke)
    #expect(buf1 === buf2)
}

@Test func strokeCacheReturnsDifferentBuffersForDifferentIDs() throws {
    let renderDevice = try RenderDevice.make()
    let cache = StrokeCache(renderDevice: renderDevice)
    let s1 = sampleStroke(id: 1)
    let s2 = sampleStroke(id: 2)
    let b1 = cache.buffer(for: s1)
    let b2 = cache.buffer(for: s2)
    #expect(b1 !== b2)
}

@Test func strokeCacheEvictDropsBuffer() throws {
    let renderDevice = try RenderDevice.make()
    let cache = StrokeCache(renderDevice: renderDevice)
    let stroke = sampleStroke(id: 7)
    let b1 = cache.buffer(for: stroke)
    cache.evict(id: 7)
    let b2 = cache.buffer(for: stroke)
    #expect(b1 !== b2, "After eviction, the cache should re-tessellate and return a new buffer")
}

@Test func strokeCacheCountReportsEntryCount() throws {
    let renderDevice = try RenderDevice.make()
    let cache = StrokeCache(renderDevice: renderDevice)
    #expect(cache.count == 0)
    _ = cache.buffer(for: sampleStroke(id: 1))
    _ = cache.buffer(for: sampleStroke(id: 2))
    _ = cache.buffer(for: sampleStroke(id: 3))
    #expect(cache.count == 3)
    cache.evict(id: 2)
    #expect(cache.count == 2)
}

@Test func strokeCacheReconcileKeepsOnlyVisibleStrokes() throws {
    let renderDevice = try RenderDevice.make()
    let cache = StrokeCache(renderDevice: renderDevice)
    _ = cache.buffer(for: sampleStroke(id: 1))
    _ = cache.buffer(for: sampleStroke(id: 2))
    _ = cache.buffer(for: sampleStroke(id: 3))
    cache.reconcile(activeIDs: [1, 3])
    #expect(cache.count == 2)
    #expect(cache.containsBuffer(forID: 1))
    #expect(cache.containsBuffer(forID: 3))
    #expect(!cache.containsBuffer(forID: 2))
}
