import Foundation
import simd

public struct StrokeVertex: Equatable, Sendable {
    public var position: SIMD2<Float>
    public var color: SIMD4<Float>
    public var sdfDist: Float

    public init(position: SIMD2<Float>, color: SIMD4<Float>, sdfDist: Float) {
        self.position = position
        self.color = color
        self.sdfDist = sdfDist
    }
}

public enum StrokeTessellator {

    public static func tessellate(outline: PerfectFreehand.StrokeOutline, color: SIMD4<Float>) -> [StrokeVertex] {
        switch outline {
        case .empty:
            return []
        case .ribbon(let left, let right):
            return tessellateRibbon(left: left, right: right, color: color)
        case .dot(let polygon):
            return tessellateDot(polygon: polygon, color: color)
        }
    }

    private static func tessellateRibbon(
        left: [SIMD2<Double>],
        right: [SIMD2<Double>],
        color: SIMD4<Float>
    ) -> [StrokeVertex] {
        let n = min(left.count, right.count)
        var out: [StrokeVertex] = []
        out.reserveCapacity(n * 2)
        for i in 0..<n {
            let lp = SIMD2<Float>(Float(left[i].x), Float(left[i].y))
            let rp = SIMD2<Float>(Float(right[i].x), Float(right[i].y))
            out.append(StrokeVertex(position: lp, color: color, sdfDist: 1))
            out.append(StrokeVertex(position: rp, color: color, sdfDist: -1))
        }
        return out
    }

    private static func tessellateDot(polygon: [SIMD2<Double>], color: SIMD4<Float>) -> [StrokeVertex] {
        guard polygon.count >= 3 else { return [] }
        var cx: Double = 0
        var cy: Double = 0
        for p in polygon { cx += p.x; cy += p.y }
        cx /= Double(polygon.count)
        cy /= Double(polygon.count)
        let center = SIMD2<Float>(Float(cx), Float(cy))

        var out: [StrokeVertex] = []
        out.reserveCapacity(polygon.count * 3)
        for i in 0..<polygon.count {
            let next = (i + 1) % polygon.count
            let p0 = SIMD2<Float>(Float(polygon[i].x),    Float(polygon[i].y))
            let p1 = SIMD2<Float>(Float(polygon[next].x), Float(polygon[next].y))
            let s0: Float = (i % 2 == 0) ? 1 : -1
            let s1: Float = (next % 2 == 0) ? 1 : -1
            out.append(StrokeVertex(position: center, color: color, sdfDist: 0))
            out.append(StrokeVertex(position: p0,     color: color, sdfDist: s0))
            out.append(StrokeVertex(position: p1,     color: color, sdfDist: s1))
        }
        return out
    }
}
