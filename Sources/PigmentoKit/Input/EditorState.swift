import Foundation

public enum Tool: Sendable, Equatable {
    case pen
    case eraser
    case hand
}

@MainActor
public final class EditorState {
    public private(set) var tool: Tool = .pen
    public private(set) var colorIndex: UInt8 = 0
    public private(set) var widthLevel: UInt8 = 1

    private var toolBeforeHand: Tool?

    public init() {}

    public func selectColor(_ index: UInt8) {
        colorIndex = min(index, 7)
    }

    public func selectWidth(_ level: UInt8) {
        widthLevel = min(level, 2)
    }

    public func incrementWidth() {
        widthLevel = min(widthLevel &+ 1, 2)
    }

    public func decrementWidth() {
        if widthLevel > 0 { widthLevel &-= 1 }
    }

    public func setTool(_ newTool: Tool) {
        if tool != .hand { toolBeforeHand = nil }
        tool = newTool
    }

    public func toggleEraser() {
        tool = (tool == .eraser) ? .pen : .eraser
    }

    public func beginHandToolHold() {
        if tool != .hand { toolBeforeHand = tool }
        tool = .hand
    }

    public func endHandToolHold() {
        guard tool == .hand else { return }
        tool = toolBeforeHand ?? .pen
        toolBeforeHand = nil
    }
}
