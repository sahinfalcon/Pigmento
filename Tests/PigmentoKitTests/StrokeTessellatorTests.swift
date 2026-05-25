import Testing
import simd
@testable import PigmentoKit

@Test func tessellateEmptyOutlineYieldsNoVertices() {
    let vertices = StrokeTessellator.tessellate(outline: .empty, color: SIMD4<Float>(1, 0, 0, 1))
    #expect(vertices.isEmpty)
}

@Test func tessellateRibbonProducesTriangleStripVertices() {
    let left: [SIMD2<Double>]  = [SIMD2(x: 0, y: 1), SIMD2(x: 10, y: 1), SIMD2(x: 20, y: 1)]
    let right: [SIMD2<Double>] = [SIMD2(x: 0, y: -1), SIMD2(x: 10, y: -1), SIMD2(x: 20, y: -1)]
    let vertices = StrokeTessellator.tessellate(
        outline: .ribbon(left: left, right: right),
        color: SIMD4<Float>(0.5, 0.5, 0.5, 1)
    )
    #expect(vertices.count == 6)
    #expect(vertices[0].position == SIMD2<Float>(0, 1))
    #expect(vertices[1].position == SIMD2<Float>(0, -1))
    #expect(vertices[2].position == SIMD2<Float>(10, 1))
    #expect(vertices[3].position == SIMD2<Float>(10, -1))
}

@Test func tessellateRibbonAssignsSDFDistanceByCenterlineSide() {
    let left: [SIMD2<Double>]  = [SIMD2(x: 0, y: 1)]
    let right: [SIMD2<Double>] = [SIMD2(x: 0, y: -1)]
    let vertices = StrokeTessellator.tessellate(
        outline: .ribbon(left: left, right: right),
        color: SIMD4<Float>(1, 1, 1, 1)
    )
    #expect(vertices.count == 2)
    #expect(vertices[0].sdfDist == 1)
    #expect(vertices[1].sdfDist == -1)
}

@Test func tessellateRibbonPropagatesColorToEveryVertex() {
    let left: [SIMD2<Double>]  = [SIMD2(x: 0, y: 1), SIMD2(x: 10, y: 1)]
    let right: [SIMD2<Double>] = [SIMD2(x: 0, y: -1), SIMD2(x: 10, y: -1)]
    let color = SIMD4<Float>(0.85, 0.25, 0.17, 1.0)
    let vertices = StrokeTessellator.tessellate(
        outline: .ribbon(left: left, right: right),
        color: color
    )
    for v in vertices {
        #expect(v.color == color)
    }
}

@Test func tessellateDotProducesTriangleFanList() {
    let polygon: [SIMD2<Double>] = [
        SIMD2(x: 1, y: 0), SIMD2(x: 0, y: 1), SIMD2(x: -1, y: 0), SIMD2(x: 0, y: -1)
    ]
    let vertices = StrokeTessellator.tessellate(
        outline: .dot(polygon: polygon),
        color: SIMD4<Float>(1, 1, 1, 1)
    )
    #expect(vertices.count == polygon.count * 3)
    #expect(vertices[0].position.x == 0)
    #expect(vertices[0].position.y == 0)
    #expect(vertices[1].position == SIMD2<Float>(1, 0))
    #expect(vertices[2].position == SIMD2<Float>(0, 1))
}

@Test func tessellateDotCenterVertexHasZeroSDFDistance() {
    let polygon: [SIMD2<Double>] = [
        SIMD2(x: 1, y: 0), SIMD2(x: 0, y: 1), SIMD2(x: -1, y: 0), SIMD2(x: 0, y: -1)
    ]
    let vertices = StrokeTessellator.tessellate(
        outline: .dot(polygon: polygon),
        color: SIMD4<Float>(1, 1, 1, 1)
    )
    #expect(vertices[0].sdfDist == 0)
    #expect(vertices[3].sdfDist == 0)
    #expect(abs(vertices[1].sdfDist) == 1)
}
