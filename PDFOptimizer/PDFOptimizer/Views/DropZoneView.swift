import SwiftUI
import UniformTypeIdentifiers

struct DropZoneView: View {
    let isTargeted: Bool
    let action: ([URL]) -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.richtext")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)

            Text("Drop PDFs or images here")
                .font(.title3.weight(.semibold))

            Text("Supports PDF, JPEG, and PNG. Images are converted to PDF on export.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 160)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isTargeted ? Color.accentColor.opacity(0.12) : Color(NSColor.controlBackgroundColor))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [8, 8]))
                .foregroundStyle(isTargeted ? Color.accentColor : Color.secondary.opacity(0.35))
        }
        .contentShape(Rectangle())
    }
}
