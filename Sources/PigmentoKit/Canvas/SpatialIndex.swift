import Foundation

public final class StrokeQuadtree {
    private final class Node {
        var bounds: CanvasRect
        var depth: Int
        var entries: [(StrokeID, CanvasRect)] = []
        var children: [Node]? = nil

        init(bounds: CanvasRect, depth: Int) {
            self.bounds = bounds
            self.depth = depth
        }
    }

    private let root: Node
    private let leafCapacity: Int
    private let maxDepth: Int
    private var totalCount: Int = 0

    public var count: Int { totalCount }

    public init(rootBounds: CanvasRect, leafCapacity: Int = 16, maxDepth: Int = 12) {
        self.root = Node(bounds: rootBounds, depth: 0)
        self.leafCapacity = leafCapacity
        self.maxDepth = maxDepth
    }

    public func insert(id: StrokeID, bounds: CanvasRect) {
        insert(into: root, id: id, bounds: bounds)
        totalCount += 1
    }

    public func remove(id: StrokeID, bounds: CanvasRect) {
        if remove(from: root, id: id, bounds: bounds) {
            totalCount -= 1
        }
    }

    public func query(_ rect: CanvasRect) -> [StrokeID] {
        var out: [StrokeID] = []
        var seen: Set<StrokeID> = []
        query(node: root, rect: rect, into: &out, seen: &seen)
        return out
    }

    public func nearestStrokes(to point: CanvasPoint, within radius: Double) -> [StrokeID] {
        let probe = CanvasRect(
            origin: .init(x: point.x - radius, y: point.y - radius),
            size:   .init(x: radius * 2, y: radius * 2)
        )
        return query(probe)
    }

    private func insert(into node: Node, id: StrokeID, bounds: CanvasRect) {
        if let children = node.children {
            for child in children where child.bounds.intersects(bounds) {
                insert(into: child, id: id, bounds: bounds)
            }
            return
        }
        node.entries.append((id, bounds))
        if node.entries.count > leafCapacity && node.depth < maxDepth {
            subdivide(node)
        }
    }

    private func subdivide(_ node: Node) {
        let halfW = node.bounds.size.x / 2
        let halfH = node.bounds.size.y / 2
        let x = node.bounds.origin.x
        let y = node.bounds.origin.y
        let nextDepth = node.depth + 1
        let children = [
            Node(bounds: CanvasRect(origin: .init(x: x,         y: y),         size: .init(x: halfW, y: halfH)), depth: nextDepth),
            Node(bounds: CanvasRect(origin: .init(x: x + halfW, y: y),         size: .init(x: halfW, y: halfH)), depth: nextDepth),
            Node(bounds: CanvasRect(origin: .init(x: x,         y: y + halfH), size: .init(x: halfW, y: halfH)), depth: nextDepth),
            Node(bounds: CanvasRect(origin: .init(x: x + halfW, y: y + halfH), size: .init(x: halfW, y: halfH)), depth: nextDepth),
        ]
        let toRedistribute = node.entries
        node.entries.removeAll()
        node.children = children
        for (id, bounds) in toRedistribute {
            for child in children where child.bounds.intersects(bounds) {
                insert(into: child, id: id, bounds: bounds)
            }
        }
    }

    private func remove(from node: Node, id: StrokeID, bounds: CanvasRect) -> Bool {
        if let children = node.children {
            var removedSomewhere = false
            for child in children where child.bounds.intersects(bounds) {
                if remove(from: child, id: id, bounds: bounds) {
                    removedSomewhere = true
                }
            }
            return removedSomewhere
        }
        if let idx = node.entries.firstIndex(where: { $0.0 == id }) {
            node.entries.remove(at: idx)
            return true
        }
        return false
    }

    private func query(node: Node, rect: CanvasRect, into out: inout [StrokeID], seen: inout Set<StrokeID>) {
        guard node.bounds.intersects(rect) else { return }
        if let children = node.children {
            for child in children {
                query(node: child, rect: rect, into: &out, seen: &seen)
            }
            return
        }
        for (id, b) in node.entries where b.intersects(rect) {
            if seen.insert(id).inserted {
                out.append(id)
            }
        }
    }
}
