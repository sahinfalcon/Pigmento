import Foundation

public enum RDPSimplifier {
    public static func simplify(_ samples: [StrokeSample], epsilon: Double) -> [StrokeSample] {
        guard samples.count >= 3 else { return samples }

        var keep = [Bool](repeating: false, count: samples.count)
        keep[0] = true
        keep[samples.count - 1] = true
        recurse(samples: samples, start: 0, end: samples.count - 1, epsilon: epsilon, keep: &keep)
        return zip(samples, keep).compactMap { $0.1 ? $0.0 : nil }
    }

    private static func recurse(samples: [StrokeSample], start: Int, end: Int, epsilon: Double, keep: inout [Bool]) {
        guard end - start > 1 else { return }
        let a = samples[start]
        let b = samples[end]

        var maxDist: Double = 0
        var maxIdx = start
        for i in (start + 1)..<end {
            let d = perpendicularDistance(p: samples[i], a: a, b: b)
            if d > maxDist {
                maxDist = d
                maxIdx = i
            }
        }

        if maxDist > epsilon {
            keep[maxIdx] = true
            recurse(samples: samples, start: start, end: maxIdx, epsilon: epsilon, keep: &keep)
            recurse(samples: samples, start: maxIdx, end: end,    epsilon: epsilon, keep: &keep)
        }
    }

    private static func perpendicularDistance(p: StrokeSample, a: StrokeSample, b: StrokeSample) -> Double {
        let px = Double(p.x), py = Double(p.y)
        let ax = Double(a.x), ay = Double(a.y)
        let bx = Double(b.x), by = Double(b.y)
        let dx = bx - ax
        let dy = by - ay
        let len2 = dx * dx + dy * dy
        if len2 == 0 {
            let qx = px - ax, qy = py - ay
            return (qx * qx + qy * qy).squareRoot()
        }
        let num = abs(dy * px - dx * py + bx * ay - by * ax)
        return num / len2.squareRoot()
    }
}
