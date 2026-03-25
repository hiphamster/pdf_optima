import Foundation

struct OptimizationResult: Equatable {
    let outputURL: URL
    let finalSize: Int64
    let bytesSaved: Int64
    let reductionFraction: Double
    let estimatedOutputSize: Int64?
}
