import Testing
import Metal
@testable import PigmentoKit

@Test func renderDeviceInitializesWithSystemMetalDevice() throws {
    let dev = try RenderDevice.make()
    #expect(dev.device.name.isEmpty == false)
}

@Test func renderDevicePipelineStateIsCreated() throws {
    let dev = try RenderDevice.make()
    _ = dev.strokePipelineState
}

@Test func renderDeviceLibraryExposesVertexAndFragmentFunctions() throws {
    let dev = try RenderDevice.make()
    #expect(dev.library.makeFunction(name: "stroke_vertex_main") != nil)
    #expect(dev.library.makeFunction(name: "stroke_fragment_main") != nil)
}

@Test func renderDeviceCanMakeCommandBuffer() throws {
    let dev = try RenderDevice.make()
    #expect(dev.commandQueue.makeCommandBuffer() != nil)
}
