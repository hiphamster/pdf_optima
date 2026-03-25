import AppKit
import PDFKit
import SwiftUI

struct PDFPreviewView: View {
    let url: URL?
    private let previewPadding: CGFloat = 24

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(NSColor.textBackgroundColor))

                if let image = previewImage(for: geometry.size) {
                    Image(nsImage: image)
                        .interpolation(.high)
                        .frame(width: image.size.width, height: image.size.height)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(previewPadding)
                } else {
                    ContentUnavailableView("No Preview", systemImage: "doc", description: Text("Choose a PDF to preview it here."))
                        .padding()
                }
            }
        }
    }

    private func previewImage(for size: CGSize) -> NSImage? {
        guard
            let url,
            let document = PDFDocument(url: url),
            let page = document.page(at: 0)
        else {
            return nil
        }

        let availableSize = CGSize(
            width: max(size.width - (previewPadding * 2), 1),
            height: max(size.height - (previewPadding * 2), 1)
        )

        return page.thumbnail(of: availableSize, for: .mediaBox)
    }
}
