import Testing
@testable import PigmentoKit

@Test func cameraIdentityProjectAndUnproject() {
    let cam = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0, viewportSize: .init(width: 800, height: 600))
    let screen = cam.project(.init(x: 100, y: 50))
    #expect(screen == ScreenPoint(x: 100, y: 50))
    let canvas = cam.unproject(.init(x: 100, y: 50))
    #expect(canvas == CanvasPoint(x: 100, y: 50))
}

@Test func cameraScalesByZoom() {
    let cam = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 2.0, viewportSize: .init(width: 800, height: 600))
    let screen = cam.project(.init(x: 100, y: 50))
    #expect(screen == ScreenPoint(x: 200, y: 100))
    let canvas = cam.unproject(.init(x: 200, y: 100))
    #expect(canvas == CanvasPoint(x: 100, y: 50))
}

@Test func cameraTranslatesByOrigin() {
    let cam = ViewportCamera(origin: .init(x: 50, y: 30), zoom: 1.0, viewportSize: .init(width: 800, height: 600))
    let screen = cam.project(.init(x: 100, y: 50))
    #expect(screen == ScreenPoint(x: 50, y: 20))
}

@Test func cameraCanvasRectForScreenRect() {
    let cam = ViewportCamera(origin: .init(x: 100, y: 50), zoom: 2.0, viewportSize: .init(width: 800, height: 600))
    let rect = cam.canvasRect(forScreenRect: ScreenRect(origin: .init(x: 0, y: 0), size: .init(width: 800, height: 600)))
    #expect(rect.minX == 100)
    #expect(rect.minY == 50)
    #expect(rect.maxX == 500)
    #expect(rect.maxY == 350)
}

@Test func cameraVisibleCanvasRectUsesItsOwnViewport() {
    let cam = ViewportCamera(origin: .init(x: 100, y: 50), zoom: 2.0, viewportSize: .init(width: 800, height: 600))
    let visible = cam.visibleCanvasRect()
    #expect(visible.minX == 100)
    #expect(visible.minY == 50)
    #expect(visible.maxX == 500)
    #expect(visible.maxY == 350)
}

@Test func cameraCursorAnchoredZoomKeepsCanvasPointStable() {
    var cam = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0, viewportSize: .init(width: 800, height: 600))
    let anchorScreen = ScreenPoint(x: 400, y: 300)
    let canvasAt400 = cam.unproject(anchorScreen)
    cam.zoom(by: 2.0, anchoredAt: anchorScreen)
    let canvasAfter = cam.unproject(anchorScreen)
    #expect(abs(canvasAt400.x - canvasAfter.x) < 1e-9)
    #expect(abs(canvasAt400.y - canvasAfter.y) < 1e-9)
    #expect(cam.zoom == 2.0)
}

@Test func cameraZoomClampedToRange() {
    var cam = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0, viewportSize: .init(width: 800, height: 600))
    cam.zoom(by: 100, anchoredAt: .init(x: 0, y: 0))
    #expect(cam.zoom == 4.0)
    cam.zoom(by: 0.001, anchoredAt: .init(x: 0, y: 0))
    #expect(cam.zoom == 0.25)
}
