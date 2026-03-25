import Foundation

struct OptimizationSettings: Codable, Equatable {
    var preset: CompressionPreset = .balanced
    var downsampleDPI: Double = 144
    var jpegQuality: Double = 0.62
    var convertToGrayscale: Bool = false
    var convertToMonochrome: Bool = false
    var removeMetadata: Bool = true
    var flattenAnnotations: Bool = true
    var discardThumbnails: Bool = true

    static let light = OptimizationSettings(
        preset: .light,
        downsampleDPI: 180,
        jpegQuality: 0.78,
        convertToGrayscale: false,
        convertToMonochrome: false,
        removeMetadata: true,
        flattenAnnotations: false,
        discardThumbnails: true
    )

    static let balanced = OptimizationSettings(
        preset: .balanced,
        downsampleDPI: 144,
        jpegQuality: 0.62,
        convertToGrayscale: false,
        convertToMonochrome: false,
        removeMetadata: true,
        flattenAnnotations: true,
        discardThumbnails: true
    )

    static let strong = OptimizationSettings(
        preset: .strong,
        downsampleDPI: 110,
        jpegQuality: 0.48,
        convertToGrayscale: false,
        convertToMonochrome: false,
        removeMetadata: true,
        flattenAnnotations: true,
        discardThumbnails: true
    )

    static let maximum = OptimizationSettings(
        preset: .maximum,
        downsampleDPI: 96,
        jpegQuality: 0.34,
        convertToGrayscale: true,
        convertToMonochrome: false,
        removeMetadata: true,
        flattenAnnotations: true,
        discardThumbnails: true
    )

    static func presetDefaults(for preset: CompressionPreset) -> OptimizationSettings {
        switch preset {
        case .light:
            return OptimizationSettings.light
        case .balanced:
            return OptimizationSettings.balanced
        case .strong:
            return OptimizationSettings.strong
        case .maximum:
            return OptimizationSettings.maximum
        case .advanced:
            var settings = OptimizationSettings.balanced
            settings.preset = .advanced
            return settings
        }
    }

    var effectiveDPI: CGFloat { max(36, min(downsampleDPI, 300)) }
    var effectiveJPEGQuality: CGFloat { max(0.1, min(jpegQuality, 1.0)) }
}
