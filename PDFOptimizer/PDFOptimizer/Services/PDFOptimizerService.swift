import AppKit
import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers

actor PDFOptimizerService {
    func optimize(
        item: PDFFileItem,
        settings: OptimizationSettings,
        progress: @escaping @Sendable (Double) async -> Void
    ) async throws -> OptimizationResult {
        if item.sourceKind == .image {
            return try await optimizeImageItem(item: item, settings: settings, progress: progress)
        }

        let document = try makeDocument(for: item)

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("pdf")

        guard let consumer = CGDataConsumer(url: tempURL as CFURL) else {
            throw PDFOptimizerError.exportFailed("Could not prepare the output file.")
        }

        let mediaBox = document.page(at: 0)?.bounds(for: .mediaBox) ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        var pdfInfo: [CFString: Any] = [
            kCGPDFContextCreator: "PDF Optimizer",
            kCGPDFContextAuthor: "PDF Optimizer"
        ]

        if settings.removeMetadata {
            pdfInfo[kCGPDFContextTitle] = item.fileName
            pdfInfo[kCGPDFContextSubject] = "Optimized PDF"
        } else {
            pdfInfo[kCGPDFContextTitle] = item.fileName
        }

        guard let context = CGContext(consumer: consumer, mediaBox: nil, pdfInfo as CFDictionary) else {
            throw PDFOptimizerError.exportFailed("Could not start writing the optimized PDF.")
        }

        for pageIndex in 0..<document.pageCount {
            try Task.checkCancellation()

            guard let page = document.page(at: pageIndex) else {
                throw PDFOptimizerError.renderFailed(page: pageIndex)
            }

            let sourceBounds = page.bounds(for: .mediaBox)
            let bounds = displayBounds(for: sourceBounds, rotation: page.rotation)
            let renderedData = try renderPageData(
                page: page,
                pageIndex: pageIndex,
                outputBounds: bounds,
                settings: settings
            )

            guard let imageSource = CGImageSourceCreateWithData(renderedData as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
            else {
                throw PDFOptimizerError.renderFailed(page: pageIndex)
            }

            let outputBounds = bounds.isEmpty ? normalizedBounds(for: mediaBox) : bounds
            var box = outputBounds
            context.beginPage(mediaBox: &box)
            context.saveGState()

            context.setFillColor(NSColor.white.cgColor)
            context.fill(box)
            context.interpolationQuality = interpolationQuality(for: settings.preset)
            context.draw(image, in: box)
            context.restoreGState()
            context.endPage()

            await progress(Double(pageIndex + 1) / Double(max(document.pageCount, 1)))
        }

        context.closePDF()

        let finalSize = try fileSize(for: tempURL)
        let saved = max(0, item.originalSize - finalSize)
        let reduction = item.originalSize > 0 ? Double(saved) / Double(item.originalSize) : 0

        return OptimizationResult(
            outputURL: tempURL,
            finalSize: finalSize,
            bytesSaved: saved,
            reductionFraction: reduction,
            estimatedOutputSize: finalSize
        )
    }

    private func optimizeImageItem(
        item: PDFFileItem,
        settings: OptimizationSettings,
        progress: @escaping @Sendable (Double) async -> Void
    ) async throws -> OptimizationResult {
        guard let image = NSImage(contentsOf: item.sourceURL) else {
            throw PDFOptimizerError.unsupportedFile(item.fileName)
        }

        let pageRect = pageRectForImage(image.size)
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("pdf")

        let compressedData = try makeOptimizedImageData(from: image, pageRect: pageRect, settings: settings)
        guard let imageSource = CGImageSourceCreateWithData(compressedData as CFData, nil),
              let optimizedImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else {
            throw PDFOptimizerError.exportFailed("Could not generate optimized image data.")
        }

        guard let consumer = CGDataConsumer(url: tempURL as CFURL) else {
            throw PDFOptimizerError.exportFailed("Could not prepare the output file.")
        }

        let pdfInfo: [CFString: Any] = [
            kCGPDFContextCreator: "PDF Optimizer",
            kCGPDFContextTitle: item.fileName
        ]

        guard let context = CGContext(consumer: consumer, mediaBox: nil, pdfInfo as CFDictionary) else {
            throw PDFOptimizerError.exportFailed("Could not start writing the optimized PDF.")
        }

        var mediaBox = pageRect
        context.beginPage(mediaBox: &mediaBox)
        context.setFillColor(NSColor.white.cgColor)
        context.fill(mediaBox)
        context.interpolationQuality = interpolationQuality(for: settings.preset)

        let drawRect = aspectFitRect(for: CGSize(width: optimizedImage.width, height: optimizedImage.height), in: mediaBox.insetBy(dx: 18, dy: 18))
        context.draw(optimizedImage, in: drawRect)
        context.endPage()
        context.closePDF()

        await progress(1.0)

        let finalSize = try fileSize(for: tempURL)
        let saved = max(0, item.originalSize - finalSize)
        let reduction = item.originalSize > 0 ? Double(saved) / Double(item.originalSize) : 0

        return OptimizationResult(
            outputURL: tempURL,
            finalSize: finalSize,
            bytesSaved: saved,
            reductionFraction: reduction,
            estimatedOutputSize: finalSize
        )
    }

    private func makeDocument(for item: PDFFileItem) throws -> PDFDocument {
        switch item.sourceKind {
        case .pdf:
            guard let document = PDFDocument(url: item.sourceURL) else {
                throw PDFOptimizerError.unreadablePDF(item.fileName)
            }
            return document
        case .image:
            throw PDFOptimizerError.exportFailed("Image items are optimized through the dedicated image-to-PDF pipeline.")
        }
    }

    private func renderPageData(
        page: PDFPage,
        pageIndex: Int,
        outputBounds: CGRect,
        settings: OptimizationSettings
    ) throws -> Data {
        let scale = settings.effectiveDPI / 72.0
        let width = max(Int(outputBounds.width * scale), 1)
        let height = max(Int(outputBounds.height * scale), 1)
        let thumbnail = page.thumbnail(of: CGSize(width: width, height: height), for: .mediaBox)
        guard let cgImage = thumbnail.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw PDFOptimizerError.renderFailed(page: pageIndex)
        }

        if settings.convertToMonochrome {
            return try encodeMonochromeTIFF(from: cgImage)
        }

        let rep = NSBitmapImageRep(cgImage: cgImage)
        let properties: [NSBitmapImageRep.PropertyKey: Any] = [.compressionFactor: settings.effectiveJPEGQuality]
        guard let data = rep.representation(using: .jpeg, properties: properties) else {
            throw PDFOptimizerError.exportFailed("Could not encode page image as JPEG.")
        }

        return data
    }

    private func normalizedBounds(for bounds: CGRect) -> CGRect {
        let size = bounds.isEmpty ? CGSize(width: 612, height: 792) : bounds.size
        return CGRect(origin: .zero, size: size)
    }

    private func displayBounds(for bounds: CGRect, rotation: Int) -> CGRect {
        let normalized = normalizedBounds(for: bounds)
        switch ((rotation % 360) + 360) % 360 {
        case 90, 270:
            return CGRect(origin: .zero, size: CGSize(width: normalized.height, height: normalized.width))
        default:
            return normalized
        }
    }

    private func pageRectForImage(_ imageSize: CGSize) -> CGRect {
        let portraitPage = CGSize(width: 612, height: 792)
        let landscapePage = CGSize(width: 792, height: 612)
        let pageSize = imageSize.width > imageSize.height ? landscapePage : portraitPage
        return CGRect(origin: .zero, size: pageSize)
    }

    private func aspectFitRect(for contentSize: CGSize, in bounds: CGRect) -> CGRect {
        guard contentSize.width > 0, contentSize.height > 0 else { return bounds }
        let widthRatio = bounds.width / contentSize.width
        let heightRatio = bounds.height / contentSize.height
        let scale = min(widthRatio, heightRatio)
        let fittedSize = CGSize(width: contentSize.width * scale, height: contentSize.height * scale)
        return CGRect(
            x: bounds.midX - fittedSize.width / 2,
            y: bounds.midY - fittedSize.height / 2,
            width: fittedSize.width,
            height: fittedSize.height
        )
    }

    private func makeOptimizedImageData(from image: NSImage, pageRect: CGRect, settings: OptimizationSettings) throws -> Data {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw PDFOptimizerError.exportFailed("Could not decode the source image.")
        }

        let targetPixelSize = CGSize(
            width: max(pageRect.width * settings.effectiveDPI / 72.0, 1),
            height: max(pageRect.height * settings.effectiveDPI / 72.0, 1)
        )

        let colorSpace: CGColorSpace
        let bitmapInfo: UInt32

        if settings.convertToMonochrome || settings.convertToGrayscale {
            colorSpace = CGColorSpaceCreateDeviceGray()
            bitmapInfo = CGImageAlphaInfo.none.rawValue
        } else {
            colorSpace = CGColorSpaceCreateDeviceRGB()
            bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        }

        guard let context = CGContext(
            data: nil,
            width: Int(targetPixelSize.width),
            height: Int(targetPixelSize.height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            throw PDFOptimizerError.exportFailed("Could not allocate the image optimization context.")
        }

        context.setFillColor(NSColor.white.cgColor)
        context.fill(CGRect(origin: .zero, size: targetPixelSize))
        context.interpolationQuality = interpolationQuality(for: settings.preset)
        let drawRect = aspectFitRect(for: CGSize(width: cgImage.width, height: cgImage.height), in: CGRect(origin: .zero, size: targetPixelSize))
        context.draw(cgImage, in: drawRect)

        guard let renderedImage = context.makeImage() else {
            throw PDFOptimizerError.exportFailed("Could not render the optimized image.")
        }

        if settings.convertToMonochrome {
            return try encodeMonochromeTIFF(from: renderedImage)
        }

        let imageRep = NSBitmapImageRep(cgImage: renderedImage)
        guard let data = imageRep.representation(using: .jpeg, properties: [.compressionFactor: settings.effectiveJPEGQuality]) else {
            throw PDFOptimizerError.exportFailed("Could not encode the optimized image.")
        }
        return data
    }

    private func encodeMonochromeTIFF(from image: CGImage) throws -> Data {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.tiff.identifier as CFString, 1, nil) else {
            throw PDFOptimizerError.exportFailed("Could not create monochrome image output.")
        }

        CGImageDestinationAddImage(destination, image, [
            kCGImagePropertyTIFFCompression: 4 as CFNumber
        ] as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw PDFOptimizerError.exportFailed("Could not finalize monochrome image output.")
        }

        return data as Data
    }

    private func fileSize(for url: URL) throws -> Int64 {
        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        return Int64(values.fileSize ?? 0)
    }

    private func interpolationQuality(for preset: CompressionPreset) -> CGInterpolationQuality {
        switch preset {
        case .light: .high
        case .balanced, .advanced: .medium
        case .strong: .default
        case .maximum: .low
        }
    }
}
