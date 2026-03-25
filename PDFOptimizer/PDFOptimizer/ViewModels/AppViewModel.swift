import AppKit
import Foundation
import PDFKit

@MainActor
final class AppViewModel: ObservableObject {
    enum ExportMode: String, CaseIterable, Identifiable {
        case saveAsNew
        case overwriteOriginal
        case batchFolder

        var id: String { rawValue }

        var title: String {
            switch self {
            case .saveAsNew: "Save as new file"
            case .overwriteOriginal: "Overwrite original"
            case .batchFolder: "Batch output folder"
            }
        }
    }

    @Published var files: [PDFFileItem] = []
    @Published var selectedFileID: PDFFileItem.ID?
    @Published var settings: OptimizationSettings
    @Published var isOptimizing = false
    @Published var isExporting = false
    @Published var statusMessage = "Drop PDFs or images here or choose File > Open."
    @Published var lastErrorMessage: String?
    @Published var exportMode: ExportMode = .saveAsNew

    private let optimizer = PDFOptimizerService()
    private let settingsStore = SettingsStore()
    let recentFilesStore = RecentFilesStore()

    init() {
        self.settings = settingsStore.load()
    }

    var selectedFile: PDFFileItem? {
        guard let selectedFileID else { return files.first }
        return files.first(where: { $0.id == selectedFileID }) ?? files.first
    }

    var totalOriginalSize: Int64 {
        files.reduce(0) { $0 + $1.originalSize }
    }

    var totalOptimizedSize: Int64 {
        files.compactMap(\.result?.finalSize).reduce(0, +)
    }

    var hasResults: Bool {
        files.contains(where: { $0.result != nil })
    }

    var canOptimize: Bool {
        !files.isEmpty && !isOptimizing
    }

    func addFiles(urls: [URL]) {
        guard !urls.isEmpty else {
            lastErrorMessage = PDFOptimizerError.unsupportedFile("Selection").localizedDescription
            return
        }

        var newItems: [PDFFileItem] = []
        for url in urls {
            if files.contains(where: { $0.sourceURL.standardizedFileURL == url.standardizedFileURL }) {
                continue
            }

            do {
                let item = try PDFFileItem.load(from: url)
                newItems.append(item)
                recentFilesStore.add(url)
            } catch {
                lastErrorMessage = error.localizedDescription
            }
        }

        files.append(contentsOf: newItems)
        if selectedFileID == nil {
            selectedFileID = files.first?.id
        }

        if !newItems.isEmpty {
            statusMessage = "Ready to process \(files.count) file\(files.count == 1 ? "" : "s")."
        }
    }

    func openFiles() {
        addFiles(urls: FileDialogService.chooseSourceFiles())
    }

    func openRecent(url: URL) {
        addFiles(urls: [url])
    }

    func removeFiles(at offsets: IndexSet) {
        let removedIDs = offsets.map { files[$0].id }
        files.remove(atOffsets: offsets)
        if removedIDs.contains(selectedFileID ?? UUID()) {
            selectedFileID = files.first?.id
        }
        statusMessage = files.isEmpty ? "Drop PDFs or images here or choose File > Open." : "Updated selection."
    }

    func clearAll() {
        files.removeAll()
        selectedFileID = nil
        statusMessage = "Drop PDFs or images here or choose File > Open."
    }

    func applyPreset(_ preset: CompressionPreset) {
        settings = OptimizationSettings.presetDefaults(for: preset)
        settingsStore.save(settings)
    }

    func persistSettings() {
        settingsStore.save(settings)
    }

    func optimizeAll() {
        guard !files.isEmpty else {
            lastErrorMessage = PDFOptimizerError.noFilesSelected.localizedDescription
            return
        }

        isOptimizing = true
        statusMessage = "Processing \(files.count) file\(files.count == 1 ? "" : "s")..."
        lastErrorMessage = nil

        let currentSettings = settings
        settingsStore.save(currentSettings)

        Task {
            for index in files.indices {
                files[index].processingState = .queued
                files[index].result = nil
                files[index].destinationURL = nil
            }

            for index in files.indices {
                let item = files[index]
                let itemID = item.id
                files[index].processingState = .optimizing(progress: 0)
                do {
                    let result = try await optimizer.optimize(item: item, settings: currentSettings) { progress in
                        await MainActor.run {
                            if let currentIndex = self.files.firstIndex(where: { $0.id == itemID }) {
                                self.files[currentIndex].processingState = .optimizing(progress: progress)
                            }
                        }
                    }

                    if let currentIndex = files.firstIndex(where: { $0.id == item.id }) {
                        files[currentIndex].result = result
                        files[currentIndex].processingState = .completed
                    }
                } catch let optimizerError as PDFOptimizerError {
                    if let currentIndex = files.firstIndex(where: { $0.id == item.id }) {
                        files[currentIndex].processingState = .failed(message: optimizerError.localizedDescription)
                    }
                    lastErrorMessage = optimizerError.localizedDescription
                } catch {
                    if let currentIndex = files.firstIndex(where: { $0.id == item.id }) {
                        files[currentIndex].processingState = .failed(message: error.localizedDescription)
                    }
                    lastErrorMessage = error.localizedDescription
                }
            }

            isOptimizing = false
            let successCount = files.filter { $0.result != nil }.count
            statusMessage = successCount > 0
                ? "Optimization finished for \(successCount) file\(successCount == 1 ? "" : "s")."
                : "Optimization finished with no successful output."
        }
    }

    func exportOptimizedFiles() {
        let successfulItems = files.filter { $0.result != nil }
        guard !successfulItems.isEmpty else { return }

        isExporting = true
        defer { isExporting = false }

        do {
            switch exportMode {
            case .saveAsNew:
                try exportAsNewFile(items: successfulItems)
            case .overwriteOriginal:
                try overwriteOriginalFiles(items: successfulItems)
            case .batchFolder:
                try exportToBatchFolder(items: successfulItems)
            }

            statusMessage = "Export complete."
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func exportAsNewFile(items: [PDFFileItem]) throws {
        if items.count == 1, let item = items.first, let result = item.result {
            let suggested = item.sourceURL.deletingPathExtension().lastPathComponent + " Optimized.pdf"
            guard let destination = FileDialogService.chooseExportURL(suggestedName: suggested) else { return }
            try copyOptimizedFile(from: result.outputURL, to: destination)
            updateDestination(for: item.id, destination: destination)
        } else {
            try exportToBatchFolder(items: items)
        }
    }

    private func overwriteOriginalFiles(items: [PDFFileItem]) throws {
        for item in items {
            guard let result = item.result else { continue }
            guard FileDialogService.confirmOverwrite(fileName: item.fileName) else { continue }
            try copyOptimizedFile(from: result.outputURL, to: item.sourceURL)
            updateDestination(for: item.id, destination: item.sourceURL)
        }
    }

    private func exportToBatchFolder(items: [PDFFileItem]) throws {
        guard let folderURL = FileDialogService.chooseBatchFolder() else { return }
        for item in items {
            guard let result = item.result else { continue }
            let destination = folderURL.appendingPathComponent(item.sourceURL.deletingPathExtension().lastPathComponent + " Optimized.pdf")
            try copyOptimizedFile(from: result.outputURL, to: destination)
            updateDestination(for: item.id, destination: destination)
        }
    }

    private func copyOptimizedFile(from source: URL, to destination: URL) throws {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }

        do {
            try fileManager.copyItem(at: source, to: destination)
        } catch {
            throw PDFOptimizerError.exportFailed("Could not export to \(destination.lastPathComponent).")
        }
    }

    private func updateDestination(for id: UUID, destination: URL) {
        guard let index = files.firstIndex(where: { $0.id == id }) else { return }
        files[index].destinationURL = destination
    }
}
