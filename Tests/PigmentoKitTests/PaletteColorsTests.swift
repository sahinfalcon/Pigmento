import Testing
@testable import PigmentoKit

@Test func paletteHasEightColors() {
    #expect(PigmentColor.all.count == 8)
}

@Test func paletteIndexMatchesDeclarationOrder() {
    let names = PigmentColor.all.map(\.name)
    #expect(names == [
        "Lampblack", "Vermillion", "Cadmium", "Ochre",
        "Verdigris", "Viridian", "Ultramarine", "Tyrian",
    ])
}

@Test func paletteHexValuesAreFromSpec() {
    let hexes = PigmentColor.all.map(\.hex)
    #expect(hexes == [
        "#1B1F24", "#D9402B", "#E37020", "#D6A82C",
        "#5C8A3A", "#2A8A8A", "#3650BF", "#7A3D8E",
    ])
}

@Test func chalkIsDefinedSeparatelyForDarkMode() {
    #expect(PigmentColor.chalk.hex == "#F5F1E6")
}

@Test func paletteIndicesAreContiguousFromZero() {
    for (i, color) in PigmentColor.all.enumerated() {
        #expect(color.index == UInt8(i))
    }
}
