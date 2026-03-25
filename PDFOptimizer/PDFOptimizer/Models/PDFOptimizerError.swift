import Foundation

enum PDFOptimizerError: LocalizedError, Equatable {
    case unreadablePDF(String)
    case unsupportedFile(String)
    case renderFailed(page: Int)
    case exportFailed(String)
    case noFilesSelected

    var errorDescription: String? {
        switch self {
        case .unreadablePDF(let name):
            "Could not open “\(name)” as a valid PDF."
        case .unsupportedFile(let name):
            "“\(name)” is not a supported PDF file."
        case .renderFailed(let page):
            "Failed while rendering page \(page + 1)."
        case .exportFailed(let message):
            message
        case .noFilesSelected:
            "Choose at least one PDF to optimize."
        }
    }
}
