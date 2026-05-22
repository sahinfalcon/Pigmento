import Foundation

public struct StrokeBuilder {
    public let streamline: Double
    public let vMax: Double
    public let rdpEpsilon: Double

    private struct AcceptedPoint {
        var pos: SIMD2<Double>
        var t: Double
        var v: Double
        var isStart: Bool = false
    }
    private var accepted: [AcceptedPoint] = []
    private var startTime: Double = 0

    public init(streamline: Double = 0.5, vMax: Double = 4000, rdpEpsilon: Double = 0.5) {
        self.streamline = streamline
        self.vMax = vMax
        self.rdpEpsilon = rdpEpsilon
    }

    public mutating func begin(at point: SIMD2<Double>, atTime t: Double) {
        accepted.removeAll()
        startTime = t
        accepted.append(.init(pos: point, t: 0, v: 0, isStart: true))
    }

    public mutating func append(x: Double, y: Double, t absoluteTime: Double) {
        guard let last = accepted.last else { return }
        let relTime = absoluteTime - startTime
        let raw = SIMD2(x: x, y: y)

        let factor = 1.0 - streamline
        let newPos = last.pos + (raw - last.pos) * factor

        let dt = relTime - last.t
        let dx = newPos - last.pos
        let speed = dt > 0 ? (dx.x * dx.x + dx.y * dx.y).squareRoot() / dt : 0
        let vRaw = min(speed / vMax, 1.0)
        let prevPoint = accepted.last
        let prevV = prevPoint?.v ?? 0
        let v = (prevPoint?.isStart == true) ? vRaw : 0.5 * vRaw + 0.5 * prevV

        accepted.append(.init(pos: newPos, t: relTime, v: v))
    }

    public func predictedSample(forFrameTime frameTime: Double) -> StrokeSample? {
        guard accepted.count >= 2 else { return nil }
        let last = accepted[accepted.count - 1]
        let prev = accepted[accepted.count - 2]
        let dt = last.t - prev.t
        guard dt > 0 else { return nil }
        let alpha = (frameTime - last.t - startTime) / dt
        let dir = last.pos - prev.pos
        let predictedPos = last.pos + dir * alpha
        return StrokeSample(
            x: Float(predictedPos.x),
            y: Float(predictedPos.y),
            t: Float(last.t + dt * alpha),
            v: Float(last.v)
        )
    }

    public var liveSamples: [StrokeSample] {
        accepted.map {
            StrokeSample(x: Float($0.pos.x), y: Float($0.pos.y), t: Float($0.t), v: Float($0.v))
        }
    }

    public func liveStroke(id: StrokeID, colorIndex: UInt8, widthLevel: UInt8) -> Stroke {
        Stroke(id: id, colorIndex: colorIndex, widthLevel: widthLevel, samples: liveSamples)
    }

    public mutating func finalize(id: StrokeID, colorIndex: UInt8, widthLevel: UInt8) -> Stroke {
        let raw: [StrokeSample] = accepted.map {
            StrokeSample(x: Float($0.pos.x), y: Float($0.pos.y), t: Float($0.t), v: Float($0.v))
        }
        let simplified = RDPSimplifier.simplify(raw, epsilon: rdpEpsilon)
        accepted.removeAll()
        return Stroke(id: id, colorIndex: colorIndex, widthLevel: widthLevel, samples: simplified)
    }
}
