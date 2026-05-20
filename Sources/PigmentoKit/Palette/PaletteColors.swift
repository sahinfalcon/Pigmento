public struct PigmentColor: Equatable, Hashable, Sendable {
    public let index: UInt8
    public let name: String
    public let hex: String

    public init(index: UInt8, name: String, hex: String) {
        self.index = index
        self.name = name
        self.hex = hex
    }
}

public extension PigmentColor {
    static let lampblack   = PigmentColor(index: 0, name: "Lampblack",   hex: "#1B1F24")
    static let vermillion  = PigmentColor(index: 1, name: "Vermillion",  hex: "#D9402B")
    static let cadmium     = PigmentColor(index: 2, name: "Cadmium",     hex: "#E37020")
    static let ochre       = PigmentColor(index: 3, name: "Ochre",       hex: "#D6A82C")
    static let verdigris   = PigmentColor(index: 4, name: "Verdigris",   hex: "#5C8A3A")
    static let viridian    = PigmentColor(index: 5, name: "Viridian",    hex: "#2A8A8A")
    static let ultramarine = PigmentColor(index: 6, name: "Ultramarine", hex: "#3650BF")
    static let tyrian      = PigmentColor(index: 7, name: "Tyrian",      hex: "#7A3D8E")

    /// Dark-mode replacement for `lampblack` — used as the default pen on a dark background.
    /// Not part of `all` (kept at the same index 0 as Lampblack when persisted).
    static let chalk       = PigmentColor(index: 0, name: "Chalk",       hex: "#F5F1E6")

    static let all: [PigmentColor] = [
        .lampblack, .vermillion, .cadmium, .ochre,
        .verdigris, .viridian, .ultramarine, .tyrian,
    ]

    /// Resolves a stored `colorIndex` back to its `PigmentColor`.
    /// Returns `nil` if the index is out of range for `all`.
    static func resolve(index: UInt8) -> PigmentColor? {
        guard Int(index) < all.count else { return nil }
        return all[Int(index)]
    }
}
