import Foundation
import CoreGraphics

public enum PanZoomGesture {
    public static func pan(camera: inout ViewportCamera, byScreenDelta delta: CGVector) {
        camera.origin.x -= Double(delta.dx) / camera.zoom
        camera.origin.y -= Double(delta.dy) / camera.zoom
    }

    public static func zoom(camera: inout ViewportCamera, factor: Double, anchorScreenPoint: ScreenPoint) {
        camera.zoom(by: factor, anchoredAt: anchorScreenPoint)
    }
}
