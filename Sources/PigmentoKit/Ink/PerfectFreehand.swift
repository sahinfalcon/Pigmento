import Foundation

public enum PerfectFreehand {

    public enum StrokeOutline: Sendable, Equatable {
        case empty
        case dot(polygon: [SIMD2<Double>])
        case ribbon(left: [SIMD2<Double>], right: [SIMD2<Double>])

        public var polygon: [SIMD2<Double>] {
            switch self {
            case .empty: return []
            case .dot(let p): return p
            case .ribbon(let left, let right): return left + right.reversed()
            }
        }
    }

    public struct Options: Sendable {
        public var size: Double
        public var thinning: Double
        public var smoothing: Double
        public var streamline: Double
        public var taperStart: Double
        public var taperEnd: Double

        public init(size: Double, thinning: Double, smoothing: Double, streamline: Double, taperStart: Double, taperEnd: Double) {
            self.size = size; self.thinning = thinning; self.smoothing = smoothing
            self.streamline = streamline; self.taperStart = taperStart; self.taperEnd = taperEnd
        }

        public static let defaultPen = Options(
            size: 4.0, thinning: 0.6, smoothing: 0.5, streamline: 0.5, taperStart: 0.0, taperEnd: 0.3
        )
    }

    public static func outline(samples: [StrokeSample], options: Options) -> StrokeOutline {
        guard !samples.isEmpty else { return .empty }
        if samples.count == 1 { return .dot(polygon: dot(at: samples[0], options: options)) }

        let n = samples.count
        let radii: [Double] = (0..<n).map { i in
            radius(at: i, total: n, sample: samples[i], options: options)
        }

        var left:  [SIMD2<Double>] = []
        var right: [SIMD2<Double>] = []
        left.reserveCapacity(n)
        right.reserveCapacity(n)

        for i in 0..<n {
            let p = SIMD2<Double>(x: Double(samples[i].x), y: Double(samples[i].y))
            let normal = perpendicularNormal(at: i, samples: samples)
            let offset = normal * radii[i]
            left.append(p + offset)
            right.append(p - offset)
        }

        return .ribbon(left: left, right: right)
    }

    private static func radius(at i: Int, total n: Int, sample: StrokeSample, options: Options) -> Double {
        let pressure = 1.0 - Double(sample.v)
        var r = options.size * (1.0 - options.thinning + options.thinning * pressure)
        r = max(r, 1.0)

        if options.taperStart > 0 {
            let startWindow = max(1, Int(Double(n - 1) * options.taperStart))
            if i < startWindow {
                let frac = Double(i) / Double(startWindow)
                r *= frac
            }
        }
        if options.taperEnd > 0 {
            let endWindow = max(1, Int(Double(n - 1) * options.taperEnd))
            let distFromEnd = (n - 1) - i
            if distFromEnd < endWindow {
                let frac = Double(distFromEnd) / Double(endWindow)
                r *= frac
            }
        }
        return r
    }

    private static func perpendicularNormal(at i: Int, samples: [StrokeSample]) -> SIMD2<Double> {
        let n = samples.count
        if n <= 1 { return SIMD2(x: 0, y: 1) }

        func unitSegmentNormal(from: Int, to: Int) -> SIMD2<Double>? {
            let tx = Double(samples[to].x - samples[from].x)
            let ty = Double(samples[to].y - samples[from].y)
            let length = (tx * tx + ty * ty).squareRoot()
            guard length > 0 else { return nil }
            return SIMD2(x: -ty / length, y: tx / length)
        }

        if i == 0 {
            return unitSegmentNormal(from: 0, to: 1) ?? SIMD2(x: 0, y: 1)
        }
        if i == n - 1 {
            return unitSegmentNormal(from: n - 2, to: n - 1) ?? SIMD2(x: 0, y: 1)
        }

        let nIn  = unitSegmentNormal(from: i - 1, to: i)
        let nOut = unitSegmentNormal(from: i, to: i + 1)

        guard let nIn, let nOut else {
            return nIn ?? nOut ?? SIMD2(x: 0, y: 1)
        }

        let bisector = nIn + nOut
        let bisectorLen = (bisector.x * bisector.x + bisector.y * bisector.y).squareRoot()
        if bisectorLen < 1e-6 {
            // Near-hairpin: segments are anti-parallel. Bisector vanishes. Use nIn.
            return nIn
        }
        let unitBisector = bisector / bisectorLen
        // Miter factor: how far to extend along bisector to reach the outer offset edge.
        // dot(nIn, unitBisector) = cos(half_angle); miter = 1 / cos(half_angle).
        let cosHalfAngle = nIn.x * unitBisector.x + nIn.y * unitBisector.y
        let miterFactor = cosHalfAngle > 0.001 ? 1.0 / cosHalfAngle : 1.0
        let miterLimit = 2.0
        return unitBisector * min(miterFactor, miterLimit)
    }

    private static func dot(at sample: StrokeSample, options: Options) -> [SIMD2<Double>] {
        let r = max(options.size, 1.0)
        let cx = Double(sample.x)
        let cy = Double(sample.y)
        return (0..<16).map { k in
            let theta = Double(k) * 2 * .pi / 16
            return SIMD2(x: cx + r * cos(theta), y: cy + r * sin(theta))
        }
    }
}
