import Testing
@testable import PigmentoKit

@MainActor
@Test func documentContentBoundingBoxIsNilWhenEmpty() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    #expect(doc.contentBoundingBox() == nil)
}

@MainActor
@Test func documentContentBoundingBoxUnionsStrokeBounds() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    doc.addStroke(Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 10, y: 10, t: 0, v: 0),
    ]))
    doc.addStroke(Stroke(id: 2, colorIndex: 0, widthLevel: 1, samples: [
        .init(x: 50, y: 50, t: 0, v: 0),
        .init(x: 100, y: 100, t: 0, v: 0),
    ]))
    let bbox = doc.contentBoundingBox()!
    #expect(bbox.minX <= -4 && bbox.minX >= -5)
    #expect(bbox.minY <= -4 && bbox.minY >= -5)
    #expect(bbox.maxX >= 104 && bbox.maxX <= 105)
    #expect(bbox.maxY >= 104 && bbox.maxY <= 105)
}

@MainActor
@Test func documentPeekStrokeIDIsNonMutating() {
    let doc = Document(viewportSize: .init(width: 800, height: 600))
    let peeked = doc.peekStrokeID()
    #expect(peeked == 1)
    let peekedAgain = doc.peekStrokeID()
    #expect(peekedAgain == 1)
    let allocated = doc.allocateStrokeID()
    #expect(allocated == 1)
    #expect(doc.peekStrokeID() == 2)
}

@Test func cameraZoomToFitCentersRectAndFillsViewport() {
    var camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 800, height: 600))
    let rect = CanvasRect(origin: .init(x: 900, y: 450), size: .init(x: 200, y: 100))
    camera.zoomToFit(rect, margin: 1.0)
    #expect(camera.zoom == 4.0)
    let centerScreen = camera.project(.init(x: 1000, y: 500))
    #expect(abs(centerScreen.x - 400) < 1e-6)
    #expect(abs(centerScreen.y - 300) < 1e-6)
}

@Test func cameraZoomToFitWithMarginAddsPadding() {
    let camera = ViewportCamera(origin: .init(x: 0, y: 0), zoom: 1.0,
                                viewportSize: .init(width: 800, height: 600))
    let rect = CanvasRect(origin: .init(x: -50, y: -50), size: .init(x: 100, y: 100))
    var c1 = camera
    c1.zoomToFit(rect, margin: 1.0)
    var c2 = camera
    c2.zoomToFit(rect, margin: 1.5)
    #expect(c2.zoom <= c1.zoom)
}
