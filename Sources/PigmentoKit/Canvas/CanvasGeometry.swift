import Foundation

public typealias CanvasPoint = SIMD2<Double>

public struct CanvasRect: Equatable, Hashable, Sendable {
    public var origin: CanvasPoint
    public var size: SIMD2<Double>

    public init(origin: CanvasPoint, size: SIMD2<Double>) {
        self.origin = origin
        self.size = size
    }

    public var minX: Double { origin.x }
    public var minY: Double { origin.y }
    public var maxX: Double { origin.x + size.x }
    public var maxY: Double { origin.y + size.y }

    public static let zero = CanvasRect(origin: .init(x: 0, y: 0), size: .init(x: 0, y: 0))

    public static func bounds(of points: [SIMD2<Double>], padding: Double = 0) -> CanvasRect {
        guard let first = points.first else { return .zero }
        var minX = first.x, maxX = first.x
        var minY = first.y, maxY = first.y
        for p in points.dropFirst() {
            if p.x < minX { minX = p.x }
            if p.x > maxX { maxX = p.x }
            if p.y < minY { minY = p.y }
            if p.y > maxY { maxY = p.y }
        }
        return CanvasRect(
            origin: .init(x: minX - padding, y: minY - padding),
            size:   .init(x: (maxX - minX) + 2 * padding, y: (maxY - minY) + 2 * padding)
        )
    }
}

public extension CanvasRect {
    func contains(_ point: CanvasPoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    func intersects(_ other: CanvasRect) -> Bool {
        !(other.maxX < minX || other.minX > maxX || other.maxY < minY || other.minY > maxY)
    }

    func inflated(by amount: Double) -> CanvasRect {
        CanvasRect(
            origin: .init(x: origin.x - amount, y: origin.y - amount),
            size:   .init(x: size.x + 2 * amount, y: size.y + 2 * amount)
        )
    }
}

public struct ScreenPoint: Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

public struct ScreenSize: Equatable, Hashable, Sendable {
    public var width: Double
    public var height: Double
    public init(width: Double, height: Double) { self.width = width; self.height = height }
}

public struct ScreenRect: Equatable, Hashable, Sendable {
    public var origin: ScreenPoint
    public var size: ScreenSize
    public init(origin: ScreenPoint, size: ScreenSize) {
        self.origin = origin
        self.size = size
    }
    public var minX: Double { origin.x }
    public var minY: Double { origin.y }
    public var maxX: Double { origin.x + size.width }
    public var maxY: Double { origin.y + size.height }
}
