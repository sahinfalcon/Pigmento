import Foundation
import AppKit

public enum KeyCommand: Equatable, Sendable {
    case selectColor(UInt8)
    case incrementWidth
    case decrementWidth
    case toggleEraser
    case selectPen
    case zoomIn
    case zoomOut
    case zoomToFit
    case resetZoom
    case undo
    case redo
    case clearCanvas
}

public enum KeyBindings {
    public static func command(for key: String, modifiers: NSEvent.ModifierFlags) -> KeyCommand? {
        let lower = key.lowercased()
        let hasCmd = modifiers.contains(.command)
        let hasShift = modifiers.contains(.shift)

        if hasCmd {
            switch lower {
            case "+", "=": return .zoomIn
            case "-":      return .zoomOut
            case "0":      return .zoomToFit
            case "1":      return .resetZoom
            case "z":      return hasShift ? .redo : .undo
            case "k":      return .clearCanvas
            default:       return nil
            }
        }

        if let n = Int(lower), (1...8).contains(n) {
            return .selectColor(UInt8(n - 1))
        }
        switch lower {
        case "[": return .decrementWidth
        case "]": return .incrementWidth
        case "e": return .toggleEraser
        case "b": return .selectPen
        default:  return nil
        }
    }
}
