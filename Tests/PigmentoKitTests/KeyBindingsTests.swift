import Testing
@testable import PigmentoKit
import AppKit

@Test func keyBindingsNumberKeysSelectColor() {
    for i in 1...8 {
        let key = String(i)
        let command = KeyBindings.command(for: key, modifiers: [])
        #expect(command == .selectColor(UInt8(i - 1)))
    }
}

@Test func keyBindingsBracketKeysAdjustWidth() {
    #expect(KeyBindings.command(for: "[", modifiers: []) == .decrementWidth)
    #expect(KeyBindings.command(for: "]", modifiers: []) == .incrementWidth)
}

@Test func keyBindingsToolKeys() {
    #expect(KeyBindings.command(for: "e", modifiers: []) == .toggleEraser)
    #expect(KeyBindings.command(for: "b", modifiers: []) == .selectPen)
    #expect(KeyBindings.command(for: "E", modifiers: []) == .toggleEraser)
}

@Test func keyBindingsCommandShortcutsForZoom() {
    #expect(KeyBindings.command(for: "+", modifiers: .command) == .zoomIn)
    #expect(KeyBindings.command(for: "=", modifiers: .command) == .zoomIn)
    #expect(KeyBindings.command(for: "-", modifiers: .command) == .zoomOut)
    #expect(KeyBindings.command(for: "0", modifiers: .command) == .zoomToFit)
    #expect(KeyBindings.command(for: "1", modifiers: .command) == .resetZoom)
}

@Test func keyBindingsUndoRedo() {
    #expect(KeyBindings.command(for: "z", modifiers: .command) == .undo)
    #expect(KeyBindings.command(for: "z", modifiers: [.command, .shift]) == .redo)
    #expect(KeyBindings.command(for: "Z", modifiers: [.command, .shift]) == .redo)
}

@Test func keyBindingsClearCanvas() {
    #expect(KeyBindings.command(for: "k", modifiers: .command) == .clearCanvas)
}

@Test func keyBindingsUnrecognizedReturnsNil() {
    #expect(KeyBindings.command(for: "x", modifiers: []) == nil)
    #expect(KeyBindings.command(for: "9", modifiers: []) == nil)
}

@Test func keyBindingsNumberKeyWithCommandIsNotColorSelect() {
    #expect(KeyBindings.command(for: "1", modifiers: .command) == .resetZoom)
    #expect(KeyBindings.command(for: "1", modifiers: []) == .selectColor(0))
}
