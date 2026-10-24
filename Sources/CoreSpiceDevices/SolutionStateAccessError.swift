import CoreSpiceIR

public enum SolutionStateAccessError: Error, Equatable, Sendable, CustomStringConvertible {
    case missingNodeVoltage(nodeID: Int)
    case missingBranchCurrent(branchID: Int)
    case variableIndexMismatch(expected: Int, actual: Int)
    case valueIndexOutOfBounds(index: Int, count: Int)
    case invalidLayoutDimension(Int)
    case layoutVariableCountMismatch(expected: Int, actual: Int)
    case duplicateLayoutIndex(Int)
    case groundVariableInLayout
    case frameDimensionMismatch(expected: Int, actual: Int)
    case incompatibleValidatedLayout
    case missingPreviousValidatedHistory
    case storageSizeOverflow

    public var description: String {
        switch self {
        case .missingNodeVoltage(let nodeID):
            return "Missing node-voltage variable for node \(nodeID)"
        case .missingBranchCurrent(let branchID):
            return "Missing branch-current variable for branch \(branchID)"
        case .variableIndexMismatch(let expected, let actual):
            return "Bound solution variable index \(expected) differs from state index \(actual)"
        case .valueIndexOutOfBounds(let index, let count):
            return "Solution variable index \(index) is out of bounds for \(count) values"
        case .invalidLayoutDimension(let dimension):
            return "Solution layout dimension \(dimension) is negative"
        case .layoutVariableCountMismatch(let expected, let actual):
            return "Solution layout requires \(expected) distinct variables but contains \(actual)"
        case .duplicateLayoutIndex(let index):
            return "Solution layout index \(index) is assigned more than once"
        case .groundVariableInLayout:
            return "Ground is implicit and cannot occupy a solution layout row"
        case .frameDimensionMismatch(let expected, let actual):
            return "Solution frame requires \(expected) values but contains \(actual)"
        case .incompatibleValidatedLayout:
            return "Solution frames do not share the same validated layout owner"
        case .missingPreviousValidatedHistory:
            return "Two-previous solution history requires previous solution history"
        case .storageSizeOverflow:
            return "Solution storage size is not representable"
        }
    }
}
