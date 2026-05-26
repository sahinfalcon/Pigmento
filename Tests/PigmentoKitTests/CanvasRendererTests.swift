import Testing
import Metal
import simd
@testable import PigmentoKit

private func makeOffscreenTexture(device: MTLDevice, width: Int = 256, height: Int = 256) -> MTLTexture {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .bgra8Unorm,
        width: width,
        height: height,
        mipmapped: false
    )
    descriptor.usage = [.renderTarget, .shaderRead]
    descriptor.storageMode = .shared
    return device.makeTexture(descriptor: descriptor)!
}

private func renderPassDescriptor(for texture: MTLTexture, clearColor: MTLClearColor = MTLClearColorMake(0, 0, 0, 0)) -> MTLRenderPassDescriptor {
    let rpd = MTLRenderPassDescriptor()
    rpd.colorAttachments[0].texture = texture
    rpd.colorAttachments[0].loadAction = .clear
    rpd.colorAttachments[0].storeAction = .store
    rpd.colorAttachments[0].clearColor = clearColor
    return rpd
}

private func readPixels(from texture: MTLTexture) -> [UInt8] {
    let bytesPerRow = texture.width * 4
    var bytes = [UInt8](repeating: 0, count: bytesPerRow * texture.height)
    texture.getBytes(
        &bytes,
        bytesPerRow: bytesPerRow,
        from: MTLRegionMake2D(0, 0, texture.width, texture.height),
        mipmapLevel: 0
    )
    return bytes
}

@Test func canvasRendererDrawsAStrokeWithNonZeroAlpha() throws {
    let renderDevice = try RenderDevice.make()
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 2, samples: [
        .init(x: -100, y: 0, t: 0, v: 0),
        .init(x: 100,  y: 0, t: 1, v: 0),
    ])
    let camera = ViewportCamera(
        origin: .init(x: -128, y: -128),
        zoom: 1.0,
        viewportSize: .init(width: 256, height: 256)
    )
    let snapshot = DocumentSnapshot(strokes: [stroke], camera: camera)

    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let cb = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: snapshot, into: rpd, commandBuffer: cb)
    cb.commit()
    cb.waitUntilCompleted()

    let pixels = readPixels(from: texture)
    let alphaCount = stride(from: 3, to: pixels.count, by: 4).reduce(0) { acc, idx in
        acc + (pixels[idx] > 0 ? 1 : 0)
    }
    #expect(alphaCount > 100, "Expected at least 100 visible pixels, got \(alphaCount)")
}

@Test func canvasRendererProducesEmptyOutputForEmptySnapshot() throws {
    let renderDevice = try RenderDevice.make()
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let camera = ViewportCamera(
        origin: .init(x: 0, y: 0),
        zoom: 1.0,
        viewportSize: .init(width: 256, height: 256)
    )
    let snapshot = DocumentSnapshot(strokes: [], camera: camera)

    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let cb = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: snapshot, into: rpd, commandBuffer: cb)
    cb.commit()
    cb.waitUntilCompleted()

    let pixels = readPixels(from: texture)
    let nonZero = pixels.contains { $0 > 0 }
    #expect(nonZero == false, "Empty snapshot should produce a fully-transparent texture")
}

@Test func canvasRendererCachesCommittedStrokes() throws {
    let renderDevice = try RenderDevice.make()
    let renderer = CanvasRenderer(renderDevice: renderDevice)

    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: -50, y: 0, t: 0, v: 0),
        .init(x: 50,  y: 0, t: 1, v: 0),
    ])
    let camera = ViewportCamera(
        origin: .init(x: -128, y: -128), zoom: 1.0,
        viewportSize: .init(width: 256, height: 256)
    )
    let snap = DocumentSnapshot(strokes: [stroke], camera: camera)

    let cb1 = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: snap, into: rpd, commandBuffer: cb1)
    cb1.commit()
    cb1.waitUntilCompleted()
    #expect(renderer.cache.count == 1)

    let cb2 = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: snap, into: rpd, commandBuffer: cb2)
    cb2.commit()
    cb2.waitUntilCompleted()
    #expect(renderer.cache.count == 1)
}

@Test func canvasRendererEvictsCacheForRemovedStrokes() throws {
    let renderDevice = try RenderDevice.make()
    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let s1 = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [.init(x: 0, y: 0, t: 0, v: 0)])
    let s2 = Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [.init(x: 5, y: 5, t: 0, v: 0)])
    let camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0, viewportSize: .init(width: 256, height: 256))

    let cb1 = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: DocumentSnapshot(strokes: [s1, s2], camera: camera), into: rpd, commandBuffer: cb1)
    cb1.commit()
    cb1.waitUntilCompleted()
    #expect(renderer.cache.count == 2)

    let cb2 = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: DocumentSnapshot(strokes: [s1], camera: camera), into: rpd, commandBuffer: cb2)
    cb2.commit()
    cb2.waitUntilCompleted()
    #expect(renderer.cache.count == 1)
    #expect(renderer.cache.containsBuffer(forID: 1))
    #expect(!renderer.cache.containsBuffer(forID: 2))
}

@Test func canvasRendererDrawsInProgressStrokeWithoutCaching() throws {
    let renderDevice = try RenderDevice.make()
    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let live = Stroke(id: 999, colorIndex: 1, widthLevel: 2, samples: [
        .init(x: -50, y: 0, t: 0, v: 0),
        .init(x: 50, y: 0, t: 0.05, v: 0),
    ])
    let camera = ViewportCamera(origin: .init(x: -128, y: -128), zoom: 1.0, viewportSize: .init(width: 256, height: 256))

    let cb = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(
        snapshot: DocumentSnapshot(strokes: [], camera: camera),
        inProgress: live,
        into: rpd,
        commandBuffer: cb
    )
    cb.commit()
    cb.waitUntilCompleted()
    #expect(renderer.cache.count == 0)
    let pixels = readPixels(from: texture)
    let alphaCount = stride(from: 3, to: pixels.count, by: 4).reduce(0) { acc, idx in
        acc + (pixels[idx] > 0 ? 1 : 0)
    }
    #expect(alphaCount > 50)
}

@Test func canvasRendererPlacesCanvasOriginAtTopLeftPixel() throws {
    // Regression: the CameraUniforms ↔ ViewportCamera convention must agree.
    // With `camera.origin = (0, 0)`, the canvas point (0, 0) is the canvas
    // location *under the viewport's top-left corner*, so a dot drawn there
    // must produce visible alpha at the top-left of the render target.
    let renderDevice = try RenderDevice.make()
    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 2, samples: [
        .init(x: 0, y: 0, t: 0, v: 0),
    ])
    let camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 256, height: 256))
    let snapshot = DocumentSnapshot(strokes: [stroke], camera: camera)

    let cb = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(snapshot: snapshot, into: rpd, commandBuffer: cb)
    cb.commit()
    cb.waitUntilCompleted()

    let pixels = readPixels(from: texture)
    // BGRA at pixel (0, 0) — alpha byte is at index 3.
    #expect(pixels[3] > 0, "Canvas (0, 0) with camera at origin should render at the texture's top-left pixel")
    // The dot has radius 8 (widthLevel 2), so pixels far inside the texture
    // should be untouched.
    let centerIndex = (128 * texture.width + 128) * 4 + 3
    #expect(pixels[centerIndex] == 0, "Center of texture should be empty when only a top-left dot is drawn")
}

@Test func canvasRendererDrawsLongLiveStrokeAboveSetVertexBytesLimit() throws {
    // Regression: Metal's setVertexBytes is capped at 4 KB. A live stroke with many
    // samples produces >4 KB of vertices and previously aborted the process. The
    // renderer must transparently switch to MTLBuffer above that threshold.
    let renderDevice = try RenderDevice.make()
    let renderer = CanvasRenderer(renderDevice: renderDevice)
    let texture = makeOffscreenTexture(device: renderDevice.device)
    let rpd = renderPassDescriptor(for: texture)

    // 200 samples → 400 ribbon vertices → 400 * 28 = 11,200 bytes (well past 4 KB).
    var samples: [StrokeSample] = []
    for i in 0..<200 {
        samples.append(.init(x: Float(i - 100), y: 0, t: Float(i) * 0.01, v: 0))
    }
    let live = Stroke(id: 999, colorIndex: 0, widthLevel: 1, samples: samples)
    let camera = ViewportCamera(origin: .init(x: -128, y: -128), zoom: 1.0,
                                viewportSize: .init(width: 256, height: 256))
    let cb = renderDevice.commandQueue.makeCommandBuffer()!
    renderer.draw(
        snapshot: DocumentSnapshot(strokes: [], camera: camera),
        inProgress: live,
        into: rpd,
        commandBuffer: cb
    )
    cb.commit()
    cb.waitUntilCompleted()
    // Must produce visible pixels (and, more importantly, not crash).
    let pixels = readPixels(from: texture)
    let alphaCount = stride(from: 3, to: pixels.count, by: 4).reduce(0) { acc, idx in
        acc + (pixels[idx] > 0 ? 1 : 0)
    }
    #expect(alphaCount > 100)
}
