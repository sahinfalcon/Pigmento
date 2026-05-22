import Testing
@testable import PigmentoKit

@Test func outlineEmptyInputProducesEmpty() {
    let result = PerfectFreehand.outline(samples: [], options: .defaultPen)
    #expect(result.isEmpty)
}

@Test func outlineSingleSampleProducesCircleApproximation() {
    let result = PerfectFreehand.outline(
        samples: [.init(x: 100, y: 100, t: 0, v: 0)],
        options: .init(size: 4, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0)
    )
    #expect(result.count >= 8)
    let xs = result.map(\.x)
    let ys = result.map(\.y)
    #expect((xs.min()! - 96).magnitude < 1)
    #expect((xs.max()! - 104).magnitude < 1)
    #expect((ys.min()! - 96).magnitude < 1)
    #expect((ys.max()! - 104).magnitude < 1)
}

@Test func outlineWidthVariesWithVelocity() {
    let samples: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0,    v: 0.0),
        .init(x: 50, y: 0, t: 0.05, v: 1.0),
    ]
    let opts = PerfectFreehand.Options(
        size: 10, thinning: 0.6, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0
    )
    let outline = PerfectFreehand.outline(samples: samples, options: opts)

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
    )
    let span = (outline.map(\.y).max() ?? 0) - (outline.map(\.y).min() ?? 0)
    #expect(span > 2)
}

@Test func outlineEndTaperShrinksWidthNearEnd() {
    let samples: [StrokeSample] = (0...10).map { i in
        StrokeSample(x: Float(i) * 10, y: 0, t: Float(i) * 0.05, v: 0.0)
    }
    let untapered = PerfectFreehand.outline(samples: samples, options: .init(size: 10, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0))
    let tapered   = PerfectFreehand.outline(samples: samples, options: .init(size: 10, thinning: 0, smoothing: 0, streamline: 0, taperStart: 0, taperEnd: 0.5))

    let endUntaperedSpan = spanY(untapered.filter { $0.x > 90 })
    let endTaperedSpan   = spanY(tapered.filter   { $0.x > 90 })
    #expect(endTaperedSpan < endUntaperedSpan)
}

private func spanY(_ points: [SIMD2<Double>]) -> Double {
    let ys = points.map(\.y)
    return (ys.max() ?? 0) - (ys.min() ?? 0)
}
