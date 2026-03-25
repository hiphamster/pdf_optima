import AppKit
import SwiftUI

struct ImagePreviewView: View {
    let url: URL?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(NSColor.textBackgroundColor))

            if let url, let image = NSImage(contentsOf: url) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(18)
            } else {
                ContentUnavailableView("No Preview", systemImage: "photo", description: Text("Choose an image to preview it here."))
                    .padding()
            }
        }
    }
}
