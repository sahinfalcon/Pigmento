import Testing
@testable import PigmentoKit

@Test func rdpKeepsEndpointsWithEmptyInput() {
    let result = RDPSimplifier.simplify([], epsilon: 0.5)
    #expect(result.isEmpty)
}

@Test func rdpKeepsSinglePoint() {
    let input: [StrokeSample] = [.init(x: 1, y: 1, t: 0, v: 0)]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result == input)
}

@Test func rdpKeepsBothEndpointsOfTwoPointLine() {
    let input: [StrokeSample] = [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 10, y: 0, t: 1, v: 0),
    ]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result == input)
}

@Test func rdpRemovesColinearMidPoints() {
    let input: [StrokeSample] = [
        .init(x: 0, y: 0, t: 0, v: 0),
        .init(x: 1, y: 0, t: 1, v: 0),
        .init(x: 2, y: 0, t: 2, v: 0),
        .init(x: 3, y: 0, t: 3, v: 0),
        .init(x: 10, y: 0, t: 4, v: 0),
    ]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result.count == 2)
    #expect(result.first?.x == 0)
    #expect(result.last?.x == 10)
}

@Test func rdpPreservesPointsAboveEpsilon() {
    let input: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0, v: 0),
        .init(x: 5,  y: 3, t: 1, v: 0),
        .init(x: 10, y: 0, t: 2, v: 0),
    ]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result.count == 3)
}

@Test func rdpDropsPointsBelowEpsilon() {
    let input: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0, v: 0),
        .init(x: 5,  y: 0.2, t: 1, v: 0),
        .init(x: 10, y: 0, t: 2, v: 0),
    ]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result.count == 2)
}

@Test func rdpPreservesTimeAndVelocityAttributes() {
    let input: [StrokeSample] = [
        .init(x: 0,  y: 0, t: 0,    v: 0.1),
        .init(x: 10, y: 0, t: 0.5,  v: 0.5),
    ]
    let result = RDPSimplifier.simplify(input, epsilon: 0.5)
    #expect(result.first?.t == 0)
    #expect(result.first?.v == 0.1)
    #expect(result.last?.t == 0.5)
    #expect(result.last?.v == 0.5)
}
