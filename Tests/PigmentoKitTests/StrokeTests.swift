import Testing
@testable import PigmentoKit

@Test func strokeStoresSamplesInOrder() {
    let samples: [StrokeSample] = [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 10, y: 5, t: 16, v: 0.5),
        .init(x: 20, y: 5, t: 32, v: 0.8),
    ]
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: samples)
    #expect(stroke.samples == samples)
}

@Test func strokeBoundsFitSamplesPaddedByRadius() {
    // Width level 1 → radius 4 px → bounds pad ±4 in each direction.
    // Padding is required so the spatial index (T11) can hit-test against the
    // stroke's full visual extent, not just its sample-coordinate extent.
    let samples: [StrokeSample] = [
        .init(x: 100, y: 50, t: 0, v: 0),
        .init(x: 200, y: 150, t: 16, v: 0),
        .init(x: 50,  y: 30,  t: 32, v: 0),
    ]
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 1, samples: samples)
    #expect(stroke.bounds.minX == 50 - 4)
    #expect(stroke.bounds.minY == 30 - 4)
    #expect(stroke.bounds.maxX == 200 + 4)
    #expect(stroke.bounds.maxY == 150 + 4)
}

@Test func strokeBoundsIncludeRadiusPadding() {
    // Width level 2 → radius 8 px → bounds must pad ±8 in each direction.
    let samples: [StrokeSample] = [.init(x: 100, y: 100, t: 0, v: 0)]
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 2, samples: samples)
    #expect(stroke.bounds.minX == 100 - 8)
    #expect(stroke.bounds.minY == 100 - 8)
    #expect(stroke.bounds.maxX == 100 + 8)
    #expect(stroke.bounds.maxY == 100 + 8)
}

@Test func strokeEmptySamplesProducesZeroBounds() {
    let stroke = Stroke(id: 1, colorIndex: 0, widthLevel: 0, samples: [])
    #expect(stroke.bounds == CanvasRect(origin: .init(x: 0, y: 0), size: .init(x: 0, y: 0)))
}

@Test func widthLevelMapsToBaseRadius() {
    #expect(Stroke.radius(forWidthLevel: 0) == 2.0)
    #expect(Stroke.radius(forWidthLevel: 1) == 4.0)
    #expect(Stroke.radius(forWidthLevel: 2) == 8.0)
}
