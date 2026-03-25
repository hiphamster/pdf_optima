import AppKit
import Foundation
import PDFKit

enum ProcessingState: Equatable {
    case idle
    case queued
    case optimizing(progress: Double)
    case completed
    case failed(message: String)
}

enum SourceDocumentKind: String, Codable, Equatable {
    case pdf
    case image
}

struct PDFFileItem: Identifiable, Equatable {
    let id: UUID
    let sourceURL: URL
    let sourceKind: SourceDocumentKind
    var destinationURL: URL?
    var fileName: String
    var originalSize: Int64
    var pageCount: Int
    var processingState: ProcessingState
    var result: OptimizationResult?

    init(sourceURL: URL, sourceKind: SourceDocumentKind, destinationURL: URL? = nil, fileName: String, originalSize: Int64, pageCount: Int, processingState: ProcessingState = .idle, result: OptimizationResult? = nil) {
        self.id = UUID()
        self.sourceURL = sourceURL
        self.sourceKind = sourceKind
        self.destinationURL = destinationURL
        self.fileName = fileName
        self.originalSize = originalSize
        self.pageCount = pageCount
        self.processingState = processingState
        self.result = result
    }

    static func load(from url: URL) throws -> PDFFileItem {
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .nameKey, .isRegularFileKey])
        guard values.isRegularFile == true else {
            throw PDFOptimizerError.unsupportedFile(url.lastPathComponent)
        }

        let size = Int64(values.fileSize ?? 0)
        let fileName = values.name ?? url.lastPathComponent
        let extensionName = url.pathExtension.lowercased()

        if extensionName == "pdf" {
            guard let document = PDFDocument(url: url) else {
                throw PDFOptimizerError.unreadablePDF(url.lastPathComponent)
            }

            return PDFFileItem(
                sourceURL: url,
                sourceKind: .pdf,
                fileName: fileName,
                originalSize: size,
                pageCount: document.pageCount
            )
        }

        guard Self.supportedImageExtensions.contains(extensionName), NSImage(contentsOf: url) != nil else {
            throw PDFOptimizerError.unsupportedFile(url.lastPathComponent)
        }

        return PDFFileItem(
            sourceURL: url,
            sourceKind: .image,
            fileName: fileName,
            originalSize: size,
            pageCount: 1
        )
    }

    static let supportedImageExtensions: Set<String> = ["jpg", "jpeg", "png"]
}
