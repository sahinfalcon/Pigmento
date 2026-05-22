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
        let prevIdx = max(i - 1, 0)
        let nextIdx = min(i + 1, samples.count - 1)
        let p0 = samples[prevIdx]
        let p1 = samples[nextIdx]
        let tx = Double(p1.x - p0.x)
        let ty = Double(p1.y - p0.y)
        let length = (tx * tx + ty * ty).squareRoot()
        guard length > 0 else { return SIMD2(x: 0, y: 1) }
        return SIMD2(x: -ty / length, y: tx / length)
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
