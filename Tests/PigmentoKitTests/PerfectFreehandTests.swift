import Testing
@testable import PigmentoKit

@Test func outlineEmptyInputProducesEmpty() {
    let result = PerfectFreehand.outline(samples: [], options: .defaultPen)
    #expect(result.polygon.isEmpty)
    if case .empty = result {} else { Issue.record("Expected .empty case") }
}

@Test func outlineSingleSampleProducesCircleApproximation() {
    let result = PerfectFreehand.outline(
        samples: [.init(x: 100, y: 100, t: 0, v: 0)],
        options: .init(size: 4, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0)
    )
    let polygon = result.polygon
    #expect(polygon.count >= 8)
    let xs = polygon.map(\.x)
    let ys = polygon.map(\.y)
    #expect((xs.min()! - 96).magnitude < 1)
    #expect((xs.max()! - 104).magnitude < 1)
    #expect((ys.min()! - 96).magnitude < 1)
    #expect((ys.max()! - 104).magnitude < 1)
    if case .dot = result {} else { Issue.record("Expected .dot case") }
}

@Test func outlineWidthVariesWithVelocity() {
    let samples: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0,    v: 0.0),
        .init(x: 50, y: 0, t: 0.05, v: 1.0),
    ]
    let opts = PerfectFreehand.Options(
        size: 10, thinning: 0.6, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0
    )
    let outline = PerfectFreehand.outline(samples: samples, options: opts).polygon

    let leftSide = outline.filter { $0.x < 5 }
    let rightSide = outline.filter { $0.x > 45 }
    let leftSpan  = (leftSide.map(\.y).max()  ?? 0) - (leftSide.map(\.y).min()  ?? 0)
    let rightSpan = (rightSide.map(\.y).max() ?? 0) - (rightSide.map(\.y).min() ?? 0)
    #expect(leftSpan > rightSpan)
}

@Test func outlineClampsRadiusToMinimumOne() {
    let samples: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0, v: 1.0),
        .init(x: 50, y: 0, t: 1, v: 1.0),
    ]
    let outline = PerfectFreehand.outline(
        samples: samples,
        options: .init(size: 4, thinning: 0.6, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0)
    ).polygon
    let span = (outline.map(\.y).max() ?? 0) - (outline.map(\.y).min() ?? 0)
    #expect(span > 2)
}

@Test func outlineEndTaperShrinksWidthNearEnd() {
    let samples: [StrokeSample] = (0...10).map { i in
        StrokeSample(x: Float(i) * 10, y: 0, t: Float(i) * 0.05, v: 0.0)
    }
    let untapered = PerfectFreehand.outline(samples: samples, options: .init(size: 10, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0)).polygon
    let tapered   = PerfectFreehand.outline(samples: samples, options: .init(size: 10, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0.5)).polygon

    let endUntaperedSpan = spanY(untapered.filter { $0.x > 90 })
    let endTaperedSpan   = spanY(tapered.filter   { $0.x > 90 })
    #expect(endTaperedSpan < endUntaperedSpan)
}

@Test func outlineRibbonExposesLeftAndRightSidesSeparately() {
    let samples: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0,    v: 0),
        .init(x: 50, y: 0, t: 0.05, v: 0),
    ]
    let result = PerfectFreehand.outline(samples: samples, options: .init(size: 4, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0))
    guard case .ribbon(let left, let right) = result else {
        Issue.record("Expected .ribbon case")
        return
    }
    #expect(left.count == 2)
    #expect(right.count == 2)
    // For a horizontal stroke, left side has positive y, right side has negative y.
    #expect(left.allSatisfy { $0.y > 0 })
    #expect(right.allSatisfy { $0.y < 0 })
}

@Test func outlineHandlesHairpinWithoutDivergingTooFar() {
    // A hairpin: out 50 units, sharp turn, come back nearly to origin.
    let samples: [StrokeSample] = [
        .init(x: 0,    y: 0,   t: 0,    v: 0),
        .init(x: 50,   y: 0,   t: 0.05, v: 0),
        .init(x: 0,    y: 0.5, t: 0.10, v: 0),
    ]
    let opts = PerfectFreehand.Options(size: 10, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0)
    let polygon = PerfectFreehand.outline(samples: samples, options: opts).polygon
    // No outline point should exceed miterLimit (2.0) × radius (10) past the centerline extents.
    // Centerline extends roughly from (0, 0) to (50, 0.5). Polygon vertices should be within
    // ~(−20..70) × (−20..20). All finite, no NaN.
    for p in polygon {
        #expect(p.x.isFinite)
        #expect(p.y.isFinite)
        #expect(p.x > -25 && p.x < 75)
        #expect(p.y > -25 && p.y < 25)
    }
}

private func spanY(_ points: [SIMD2<Double>]) -> Double {
    let ys = points.map(\.y)
    return (ys.max() ?? 0) - (ys.min() ?? 0)
}
