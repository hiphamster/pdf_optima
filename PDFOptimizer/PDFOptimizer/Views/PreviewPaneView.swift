import SwiftUI

struct PreviewPaneView: View {
    let item: PDFFileItem?
    private let previewSectionMaxWidth: CGFloat = 860
    private let previewCardWidth: CGFloat = 360
    private let previewBoxSize = CGSize(width: 360, height: 280)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Preview")
                .font(.headline)

            if let item {
                HStack(alignment: .top, spacing: 20) {
                    previewCard(title: "Original", subtitle: ByteCountFormatter.string(fromByteCount: item.originalSize, countStyle: .file), item: item, url: item.sourceURL)
                    previewCard(title: "Optimized", subtitle: optimizedSubtitle(for: item), item: item, url: item.result?.outputURL)
                }
                .frame(maxWidth: .infinity, alignment: .center)

                fileInfo(item: item)
                resultInfo(item: item)
            } else {
                ContentUnavailableView("No PDF Selected", systemImage: "doc", description: Text("Choose a file from the sidebar to preview it."))
            }
        }
        .frame(maxWidth: previewSectionMaxWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(20)
    }

    private func previewCard(title: String, subtitle: String, item: PDFFileItem, url: URL?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            previewContent(title: title, item: item, url: url)
        }
        .frame(width: previewCardWidth, alignment: .leading)
    }

    private func fileInfo(item: PDFFileItem) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
            GridRow {
                Text("File")
                    .foregroundStyle(.secondary)
                Text(item.fileName)
            }
            GridRow {
                Text("Pages")
                    .foregroundStyle(.secondary)
                Text("\(item.pageCount)")
            }
            GridRow {
                Text("Destination")
                    .foregroundStyle(.secondary)
                Text(item.destinationURL?.path ?? "Not exported yet")
                    .lineLimit(2)
                    .textSelection(.enabled)
            }
        }
    }

    private func optimizedSubtitle(for item: PDFFileItem) -> String {
        guard let result = item.result else { return "Run optimization to preview result" }
        return ByteCountFormatter.string(fromByteCount: result.finalSize, countStyle: .file)
    }

    @ViewBuilder
    private func previewContent(title: String, item: PDFFileItem?, url: URL?) -> some View {
        if title == "Original", let item {
            originalPreviewContent(for: item)
                .frame(width: previewBoxSize.width, height: previewBoxSize.height)
                .modifier(PreviewFrameStyle())
        } else if url == nil {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(NSColor.textBackgroundColor))
                ContentUnavailableView("No Optimized File", systemImage: "doc.badge.gearshape", description: Text("Run optimization to generate a PDF preview."))
                    .padding()
            }
            .frame(width: previewBoxSize.width, height: previewBoxSize.height)
            .modifier(PreviewFrameStyle())
        } else {
            PDFPreviewView(url: url)
                .frame(width: previewBoxSize.width, height: previewBoxSize.height)
                .modifier(PreviewFrameStyle())
        }
    }

    @ViewBuilder
    private func originalPreviewContent(for item: PDFFileItem) -> some View {
        switch item.sourceKind {
        case .image:
            ImagePreviewView(url: item.sourceURL)
        case .pdf:
            PDFPreviewView(url: item.sourceURL)
        }
    }

    @ViewBuilder
    private func resultInfo(item: PDFFileItem) -> some View {
        if let result = item.result {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    Text("New size")
                        .foregroundStyle(.secondary)
                    Text(ByteCountFormatter.string(fromByteCount: result.finalSize, countStyle: .file))
                }
                GridRow {
                    Text("Reduction")
                        .foregroundStyle(.secondary)
                    Text("\(Int(result.reductionFraction * 100))%")
                }
                GridRow {
                    Text("Bytes saved")
                        .foregroundStyle(.secondary)
                    Text(ByteCountFormatter.string(fromByteCount: result.bytesSaved, countStyle: .file))
                }
            }
        }
    }
}

private struct PreviewFrameStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color(NSColor.textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.quaternary)
            }
    }
}
