import Foundation

public struct ViewportCamera: Equatable, Sendable {
    public var origin: CanvasPoint
    public var zoom: Double
    public var viewportSize: ScreenSize

    public static let zoomRange: ClosedRange<Double> = 0.25...4.0

    public init(origin: CanvasPoint, zoom: Double, viewportSize: ScreenSize) {
        self.origin = origin
        self.zoom = max(Self.zoomRange.lowerBound, min(Self.zoomRange.upperBound, zoom))
        self.viewportSize = viewportSize
    }

    public func project(_ canvasPoint: CanvasPoint) -> ScreenPoint {
        ScreenPoint(
            x: (canvasPoint.x - origin.x) * zoom,
            y: (canvasPoint.y - origin.y) * zoom
        )
    }

    public func unproject(_ screenPoint: ScreenPoint) -> CanvasPoint {
        CanvasPoint(
            x: screenPoint.x / zoom + origin.x,
            y: screenPoint.y / zoom + origin.y
        )
    }

    public func canvasRect(forScreenRect r: ScreenRect) -> CanvasRect {
        let topLeftCanvas = unproject(.init(x: r.minX, y: r.minY))
        let botRightCanvas = unproject(.init(x: r.maxX, y: r.maxY))
        return CanvasRect(
            origin: topLeftCanvas,
            size: SIMD2(x: botRightCanvas.x - topLeftCanvas.x,
                        y: botRightCanvas.y - topLeftCanvas.y)
        )
    }

    public func visibleCanvasRect() -> CanvasRect {
        canvasRect(forScreenRect: ScreenRect(
            origin: .init(x: 0, y: 0),
            size: viewportSize
        ))
    }

    public mutating func zoom(by factor: Double, anchoredAt screenPoint: ScreenPoint) {
        let anchorCanvas = unproject(screenPoint)
        let newZoom = max(Self.zoomRange.lowerBound, min(Self.zoomRange.upperBound, zoom * factor))
        zoom = newZoom
        origin.x = anchorCanvas.x - screenPoint.x / zoom
        origin.y = anchorCanvas.y - screenPoint.y / zoom
    }

    /// Sets origin and zoom so `rect` fits inside the viewport with `margin` padding factor.
    /// `margin = 1.0` fills the viewport; `margin = 1.05` leaves 5% padding.
    public mutating func zoomToFit(_ rect: CanvasRect, margin: Double = 1.05) {
        let w = rect.size.x * max(margin, 1.0)
        let h = rect.size.y * max(margin, 1.0)
        let zx = viewportSize.width  / max(w, 1e-9)
        let zy = viewportSize.height / max(h, 1e-9)
        let clamped = Swift.max(Self.zoomRange.lowerBound, Swift.min(Self.zoomRange.upperBound, Swift.min(zx, zy)))
        zoom = clamped
        let rectCenterX = rect.origin.x + rect.size.x / 2
        let rectCenterY = rect.origin.y + rect.size.y / 2
        origin.x = rectCenterX - (viewportSize.width  / 2) / zoom
        origin.y = rectCenterY - (viewportSize.height / 2) / zoom
    }
}
