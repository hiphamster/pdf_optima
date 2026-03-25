import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
enum FileDialogService {
    static func chooseSourceFiles() -> [URL] {
        let panel = NSOpenPanel()
        panel.title = "Choose PDFs or Images"
        panel.allowedContentTypes = [.pdf, .jpeg, .png]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.prompt = "Open"
        return panel.runModal() == .OK ? panel.urls : []
    }

    static func chooseExportURL(suggestedName: String) -> URL? {
        let panel = NSSavePanel()
        panel.title = "Export Optimized PDF"
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        panel.prompt = "Save"
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func chooseBatchFolder() -> URL? {
        let panel = NSOpenPanel()
        panel.title = "Choose Output Folder"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func confirmOverwrite(fileName: String) -> Bool {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Overwrite original file?"
        alert.informativeText = "This will replace “\(fileName)” with the optimized version. The original file cannot be restored by the app."
        alert.addButton(withTitle: "Overwrite")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }
}
