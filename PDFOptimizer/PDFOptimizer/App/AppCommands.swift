import SwiftUI

struct AppCommands: Commands {
    @ObservedObject var viewModel: AppViewModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open PDF…") {
                viewModel.openFiles()
            }
            .keyboardShortcut("o", modifiers: [.command])
        }

        CommandMenu("Optimize") {
            Button("Optimize Selected PDFs") {
                viewModel.optimizeAll()
            }
            .keyboardShortcut("r", modifiers: [.command])
            .disabled(!viewModel.canOptimize)

            Button("Export Results") {
                viewModel.exportOptimizedFiles()
            }
            .keyboardShortcut("e", modifiers: [.command])
            .disabled(!viewModel.hasResults)
        }

        CommandMenu("Open Recent") {
            ForEach(viewModel.recentFilesStore.recentURLs, id: \.self) { url in
                Button(url.lastPathComponent) {
                    viewModel.openRecent(url: url)
                }
            }

            if viewModel.recentFilesStore.recentURLs.isEmpty {
                Button("No Recent Files") {
                }
                .disabled(true)
            }
        }
    }
}
