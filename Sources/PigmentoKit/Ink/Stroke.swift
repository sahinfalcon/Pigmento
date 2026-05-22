import Foundation

public typealias StrokeID = UInt64

public struct StrokeSample: Equatable, Hashable, Sendable {
    public var x: Float
    public var y: Float
    public var t: Float    // time in seconds since stroke start
    public var v: Float    // normalized velocity 0..1

    public init(x: Float, y: Float, t: Float, v: Float) {
        self.x = x; self.y = y; self.t = t; self.v = v
    }
}

public struct Stroke: Equatable, Hashable, Sendable {
    public let id: StrokeID
    public let colorIndex: UInt8   // 0..7
    public let widthLevel: UInt8   // 0..2
    public let samples: [StrokeSample]
    public let bounds: CanvasRect  // precomputed, padded by base radius

    public init(id: StrokeID, colorIndex: UInt8, widthLevel: UInt8, samples: [StrokeSample]) {
        self.id = id
        self.colorIndex = colorIndex
        self.widthLevel = widthLevel
        self.samples = samples
        self.bounds = Self.computeBounds(samples: samples, widthLevel: widthLevel)
    }

    public static func radius(forWidthLevel level: UInt8) -> Double {
        switch level {
        case 0: return 2.0
        case 1: return 4.0
        case 2: return 8.0
        default: return 4.0
        }
    }

    private static func computeBounds(samples: [StrokeSample], widthLevel: UInt8) -> CanvasRect {
        let points = samples.map { SIMD2<Double>(x: Double($0.x), y: Double($0.y)) }
        return CanvasRect.bounds(of: points, padding: radius(forWidthLevel: widthLevel))
    }
}
