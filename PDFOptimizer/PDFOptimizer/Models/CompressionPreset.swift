import Foundation

enum CompressionPreset: String, CaseIterable, Identifiable, Codable {
    case light
    case balanced
    case strong
    case maximum
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: "Light compression"
        case .balanced: "Balanced compression"
        case .strong: "Strong compression"
        case .maximum: "Maximum compression"
        case .advanced: "Advanced"
        }
    }

    var detail: String {
        switch self {
        case .light: "Higher fidelity, lighter reduction"
        case .balanced: "Good default for most PDFs"
        case .strong: "Aggressive size reduction"
        case .maximum: "Smallest practical output"
        case .advanced: "Manual control over rasterization and cleanup"
        }
    }
}
