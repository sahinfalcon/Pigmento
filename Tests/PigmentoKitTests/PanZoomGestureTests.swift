import Testing
import CoreGraphics
@testable import PigmentoKit

@Test func panTranslatesCameraOriginInCanvasUnits() {
    var camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 800, height: 600))
    PanZoomGesture.pan(camera: &camera, byScreenDelta: CGVector(dx: 100, dy: 50))
    #expect(camera.origin.x == -100)
    #expect(camera.origin.y == -50)
}

@Test func panScalesScreenDeltaByZoom() {
    var camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 2.0,
                                viewportSize: .init(width: 800, height: 600))
    PanZoomGesture.pan(camera: &camera, byScreenDelta: CGVector(dx: 100, dy: 0))
    #expect(camera.origin.x == -50)
}

@Test func zoomKeepsAnchorPointStableInCanvasSpace() {
    var camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 800, height: 600))
    let anchor = ScreenPoint(x: 400, y: 300)
    let anchorCanvas = camera.unproject(anchor)
    PanZoomGesture.zoom(camera: &camera, factor: 1.5, anchorScreenPoint: anchor)
    let anchorAfter = camera.unproject(anchor)
    #expect(abs(anchorCanvas.x - anchorAfter.x) < 1e-9)
    #expect(abs(anchorCanvas.y - anchorAfter.y) < 1e-9)
    #expect(camera.zoom == 1.5)
}

@Test func zoomClampsToCameraRange() {
    var camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 800, height: 600))
    PanZoomGesture.zoom(camera: &camera, factor: 100, anchorScreenPoint: .init(x: 0, y: 0))
    #expect(camera.zoom == 4.0)
}
