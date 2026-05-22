import Testing
@testable import PigmentoKit

private struct SeededRNG: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

private func makeRect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CanvasRect {
    CanvasRect(origin: .init(x: x, y: y), size: .init(x: w, y: h))
}

@Test func quadtreeInsertAndQueryReturnsContents() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 1000, 1000))
    q.insert(id: 1, bounds: makeRect(10, 10, 5, 5))
    q.insert(id: 2, bounds: makeRect(500, 500, 5, 5))
    let r1 = q.query(makeRect(0, 0, 100, 100))
    let r2 = q.query(makeRect(490, 490, 30, 30))
    #expect(Set(r1) == [1])
    #expect(Set(r2) == [2])
}

@Test func quadtreeQueryReturnsEmptyForFarRect() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 1000, 1000))
    q.insert(id: 1, bounds: makeRect(0, 0, 10, 10))
    let r = q.query(makeRect(500, 500, 10, 10))
    #expect(r.isEmpty)
}

@Test func quadtreeRemoveDropsStroke() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 1000, 1000))
    q.insert(id: 1, bounds: makeRect(10, 10, 5, 5))
    q.remove(id: 1, bounds: makeRect(10, 10, 5, 5))
    #expect(q.query(makeRect(0, 0, 100, 100)).isEmpty)
}

@Test func quadtreeNearestReturnsCandidatesWithinRadius() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 1000, 1000))
    q.insert(id: 1, bounds: makeRect(100, 100, 4, 4))
    q.insert(id: 2, bounds: makeRect(200, 200, 4, 4))
    let near = q.nearestStrokes(to: .init(x: 102, y: 102), within: 10)
    #expect(Set(near) == [1])
}

@Test func quadtreeSubdividesPastLeafCapacity() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 1000, 1000), leafCapacity: 4, maxDepth: 12)
    for i in 0..<100 {
        let x = Double((i * 31) % 950)
        let y = Double((i * 41) % 950)
        q.insert(id: UInt64(i + 1), bounds: makeRect(x, y, 5, 5))
    }
    let result = q.query(makeRect(0, 0, 50, 50))
    for id in result {
        #expect(id <= 100)
    }
    #expect(q.count == 100)
}

@Test func quadtreeIsCorrectUnderRandomInsertRemoveQuery() {
    let q = StrokeQuadtree(rootBounds: makeRect(0, 0, 10000, 10000))
    var truth: [StrokeID: CanvasRect] = [:]
    var rng = SeededRNG(state: 0x1234_5678_9ABC_DEF0)

    for i in 0..<500 {
        let action = Int.random(in: 0...2, using: &rng)
        let id = StrokeID(i + 1)
        switch action {
        case 0:
            let x = Double.random(in: 0...9000, using: &rng)
            let y = Double.random(in: 0...9000, using: &rng)
            let r = makeRect(x, y, 10, 10)
            q.insert(id: id, bounds: r)
            truth[id] = r
        case 1 where !truth.isEmpty:
            let pick = truth.keys.randomElement(using: &rng)!
            q.remove(id: pick, bounds: truth[pick]!)
            truth[pick] = nil
        default:
            let x = Double.random(in: 0...9000, using: &rng)
            let y = Double.random(in: 0...9000, using: &rng)
            let queryRect = makeRect(x, y, 200, 200)
            let returned = Set(q.query(queryRect))
            let expected = Set(truth.filter { $0.value.intersects(queryRect) }.map(\.key))
            #expect(returned == expected)
        }
    }
}
