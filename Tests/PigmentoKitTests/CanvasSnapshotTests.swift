import Testing
import Foundation
import Metal
import ImageIO
import CoreGraphics
import UniformTypeIdentifiers
@testable import PigmentoKit

private enum SnapshotHarness {
    static let snapshotsDir: URL = {
        URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Tests/Snapshots", isDirectory: true)
    }()

    static let gpuFamilyTag = "apple_silicon"
    static let updateMode = ProcessInfo.processInfo.environment["PIGMENTO_UPDATE_SNAPSHOTS"] == "1"

    static func referenceURL(for name: String) -> URL {
        snapshotsDir.appendingPathComponent("\(name)@\(gpuFamilyTag).png")
    }

    static func render(snapshot: DocumentSnapshot, width: Int = 256, height: Int = 256, clearColor: MTLClearColor = MTLClearColorMake(0.98, 0.97, 0.95, 1.0)) throws -> Data {
        let renderDevice = try RenderDevice.make()
        let renderer = CanvasRenderer(renderDevice: renderDevice)

        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width, height: height, mipmapped: false
        )
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .shared
        let texture = renderDevice.device.makeTexture(descriptor: descriptor)!

        let rpd = MTLRenderPassDescriptor()
        rpd.colorAttachments[0].texture = texture
        rpd.colorAttachments[0].loadAction = .clear
        rpd.colorAttachments[0].storeAction = .store
        rpd.colorAttachments[0].clearColor = clearColor

        let cb = renderDevice.commandQueue.makeCommandBuffer()!
        renderer.draw(snapshot: snapshot, into: rpd, commandBuffer: cb)
        cb.commit()
        cb.waitUntilCompleted()

        return try encodePNG(texture: texture)
    }

    private static func encodePNG(texture: MTLTexture) throws -> Data {
        let w = texture.width
        let h = texture.height
        let bytesPerRow = w * 4
        var raw = [UInt8](repeating: 0, count: bytesPerRow * h)
        texture.getBytes(&raw, bytesPerRow: bytesPerRow, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)

        var rgba = [UInt8](repeating: 0, count: raw.count)
        for i in stride(from: 0, to: raw.count, by: 4) {
            rgba[i+0] = raw[i+2]
            rgba[i+1] = raw[i+1]
            rgba[i+2] = raw[i+0]
            rgba[i+3] = raw[i+3]
        }
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let provider = CGDataProvider(data: NSData(bytes: rgba, length: rgba.count))!
        let cgImage = CGImage(
            width: w, height: h,
            bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo,
            provider: provider,
            decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )!

        let output = NSMutableData()
        let dest = CGImageDestinationCreateWithData(output, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, cgImage, nil)
        CGImageDestinationFinalize(dest)
        return output as Data
    }

    static func compareOrUpdate(name: String, snapshot: DocumentSnapshot) throws {
        let actualPNG = try render(snapshot: snapshot)
        let url = referenceURL(for: name)
        if updateMode || !FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try actualPNG.write(to: url)
            Issue.record("Wrote snapshot reference at \(url.path); re-run tests without PIGMENTO_UPDATE_SNAPSHOTS to compare.")
            return
        }
        let reference = try Data(contentsOf: url)
        guard let diffSummary = diff(actual: actualPNG, reference: reference) else {
            Issue.record("Failed to decode snapshot PNGs for \(name)")
            return
        }
        let allowedDifferingPixels = Int(0.001 * Double(diffSummary.totalPixels))
        #expect(diffSummary.differingPixels <= allowedDifferingPixels,
                "Snapshot \(name) drifted: \(diffSummary.differingPixels)/\(diffSummary.totalPixels) pixels differ (allowed \(allowedDifferingPixels))")
    }

    struct DiffSummary {
        let totalPixels: Int
        let differingPixels: Int
    }

    private static func diff(actual: Data, reference: Data) -> DiffSummary? {
        func decodePixels(_ data: Data) -> (pixels: [UInt8], w: Int, h: Int)? {
            guard let src = CGImageSourceCreateWithData(data as CFData, nil),
                  let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
            let w = img.width
            let h = img.height
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            var bytes = [UInt8](repeating: 0, count: w * h * 4)
            let ctx = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
            return (bytes, w, h)
        }
        guard let a = decodePixels(actual), let b = decodePixels(reference), a.w == b.w, a.h == b.h else {
            return nil
        }
        var differing = 0
        for i in stride(from: 0, to: a.pixels.count, by: 4) {
            let dr = abs(Int(a.pixels[i+0]) - Int(b.pixels[i+0]))
            let dg = abs(Int(a.pixels[i+1]) - Int(b.pixels[i+1]))
            let db = abs(Int(a.pixels[i+2]) - Int(b.pixels[i+2]))
            if dr > 3 || dg > 3 || db > 3 { differing += 1 }
        }
        return DiffSummary(totalPixels: a.pixels.count / 4, differingPixels: differing)
    }
}

@Test func snapshotSingleHorizontalStroke() throws {
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: -80, y: 0, t: 0,    v: 0),
        .init(x:  80, y: 0, t: 0.05, v: 0),
    ])
    let camera = ViewportCamera(origin: .init(x: -128, y: -128), zoom: 1.0,
                                viewportSize: .init(width: 256, height: 256))
    let snap = DocumentSnapshot(strokes: [stroke], camera: camera)
    try SnapshotHarness.compareOrUpdate(name: "single_horizontal_stroke", snapshot: snap)
}

@Test func snapshotMultiColorComposition() throws {
    let strokes: [Stroke] = [
        Stroke(id: 1, colorIndex: 1, widthLevel: 1, samples: [.init(x: -60, y: -40, t: 0, v: 0), .init(x: 60, y: -40, t: 0.05, v: 0)]),
        Stroke(id: 2, colorIndex: 4, widthLevel: 1, samples: [.init(x: -60, y:   0, t: 0, v: 0), .init(x: 60, y:   0, t: 0.05, v: 0)]),
        Stroke(id: 3, colorIndex: 6, widthLevel: 1, samples: [.init(x: -60, y:  40, t: 0, v: 0), .init(x: 60, y:  40, t: 0.05, v: 0)]),
    ]
    let camera = ViewportCamera(origin: .init(x: -128, y: -128), zoom: 1.0,
                                viewportSize: .init(width: 256, height: 256))
    let snap = DocumentSnapshot(strokes: strokes, camera: camera)
    try SnapshotHarness.compareOrUpdate(name: "multi_color_composition", snapshot: snap)
}

@Test func snapshotDotStroke() throws {
    let stroke = Stroke(id: 1, colorIndex: 7, widthLevel: 2, samples: [
        .init(x: 0, y: 0, t: 0, v: 0),
    ])
    let camera = ViewportCamera(origin: .init(x: -128, y: -128), zoom: 1.0,
                                viewportSize: .init(width: 256, height: 256))
    let snap = DocumentSnapshot(strokes: [stroke], camera: camera)
    try SnapshotHarness.compareOrUpdate(name: "dot_stroke", snapshot: snap)
}
