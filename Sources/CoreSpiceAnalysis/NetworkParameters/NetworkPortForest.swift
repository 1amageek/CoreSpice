/// Independent voltage differences require an acyclic graph of terminal pairs.
package struct NetworkPortForest {
    private var parents = [Int: Int]()

    package init() {}

    package mutating func insert(positive: Int, reference: Int) throws {
        let a = root(positive)
        let b = root(reference)
        guard a != b else { throw NetworkParameterError.dependentPorts }
        parents[a] = b
    }

    private func root(_ node: Int) -> Int {
        var current = node
        while let next = parents[current] { current = next }
        return current
    }
}
