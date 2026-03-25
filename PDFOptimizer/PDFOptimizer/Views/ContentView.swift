import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var isDropTargeted = false

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                FileListView(viewModel: viewModel)
                Divider()
                Button("Clear List") {
                    viewModel.clearAll()
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280)
        } detail: {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        DropZoneView(isTargeted: isDropTargeted) { urls in
                            viewModel.addFiles(urls: urls)
                        }
                        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                            handleDrop(providers: providers)
                        }

                        SettingsView(viewModel: viewModel)
                        PreviewPaneView(item: viewModel.selectedFile)
                        ResultsSummaryView(viewModel: viewModel)
                    }
                    .padding(20)
                }
            }
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        viewModel.openFiles()
                    } label: {
                        Label("Open", systemImage: "plus")
                    }
                    .keyboardShortcut("o", modifiers: [.command])

                    Button {
                        viewModel.optimizeAll()
                    } label: {
                        Label("Optimize", systemImage: "arrow.down.doc")
                    }
                    .disabled(!viewModel.canOptimize)

                    Button {
                        viewModel.exportOptimizedFiles()
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.down")
                    }
                    .disabled(!viewModel.hasResults || viewModel.isExporting)
                }
            }
        }
        .frame(minWidth: 1100, minHeight: 760)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        let supportedType = UTType.fileURL.identifier
        for provider in providers where provider.hasItemConformingToTypeIdentifier(supportedType) {
            provider.loadItem(forTypeIdentifier: supportedType, options: nil) { item, _ in
                guard
                    let data = item as? Data,
                    let url = URL(dataRepresentation: data, relativeTo: nil)
                else {
                    return
                }

                Task { @MainActor in
                    viewModel.addFiles(urls: [url])
                }
            }
        }

        return true
    }
}
