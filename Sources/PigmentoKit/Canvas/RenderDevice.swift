import Foundation
import Metal

public final class RenderDevice {
    public let device: MTLDevice
    public let commandQueue: MTLCommandQueue
    public let library: MTLLibrary
    public let strokePipelineState: MTLRenderPipelineState

    public enum InitError: Error {
        case noMetalDevice
        case noCommandQueue
        case shaderCompileFailed(String)
        case missingShaderFunction(String)
        case pipelineCreationFailed(String)
    }

    public init(device: MTLDevice) throws {
        guard let queue = device.makeCommandQueue() else {
            throw InitError.noCommandQueue
        }
        self.device = device
        self.commandQueue = queue

        let lib: MTLLibrary
        do {
            lib = try device.makeLibrary(source: StrokeShaders.source, options: nil)
        } catch {
            throw InitError.shaderCompileFailed(String(describing: error))
        }
        self.library = lib

        guard let vfn = lib.makeFunction(name: "stroke_vertex_main") else {
            throw InitError.missingShaderFunction("stroke_vertex_main")
        }
        guard let ffn = lib.makeFunction(name: "stroke_fragment_main") else {
            throw InitError.missingShaderFunction("stroke_fragment_main")
        }

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vfn
        descriptor.fragmentFunction = ffn
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        descriptor.colorAttachments[0].isBlendingEnabled = true
        descriptor.colorAttachments[0].rgbBlendOperation = .add
        descriptor.colorAttachments[0].alphaBlendOperation = .add
        descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

        let vertexDescriptor = MTLVertexDescriptor()
        vertexDescriptor.attributes[0].format = .float2
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        vertexDescriptor.attributes[1].format = .float4
        vertexDescriptor.attributes[1].offset = 8
        vertexDescriptor.attributes[1].bufferIndex = 0
        vertexDescriptor.attributes[2].format = .float
        vertexDescriptor.attributes[2].offset = 24
        vertexDescriptor.attributes[2].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = MemoryLayout<StrokeVertex>.stride
        descriptor.vertexDescriptor = vertexDescriptor

        do {
            self.strokePipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            throw InitError.pipelineCreationFailed(String(describing: error))
        }
    }

    public static func make() throws -> RenderDevice {
        guard let device = MTLCreateSystemDefaultDevice() else {
            throw InitError.noMetalDevice
        }
        return try RenderDevice(device: device)
    }
}

public struct CameraUniforms: Equatable, Sendable {
    public var translation: SIMD2<Float>
    public var scale: SIMD2<Float>

    public init(camera: ViewportCamera) {
        let halfW = Float(camera.viewportSize.width / 2)
        let halfH = Float(camera.viewportSize.height / 2)
        self.translation = SIMD2<Float>(Float(camera.origin.x), Float(camera.origin.y))
        self.scale = SIMD2<Float>(Float(camera.zoom) / halfW, -Float(camera.zoom) / halfH)
    }
}
