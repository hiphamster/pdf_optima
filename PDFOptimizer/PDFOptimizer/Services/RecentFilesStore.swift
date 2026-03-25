import Foundation

@MainActor
final class RecentFilesStore: ObservableObject {
    @Published private(set) var recentURLs: [URL] = []

    private let defaults = UserDefaults.standard
    private let key = "PDFOptimizer.recentFiles"
    private let limit = 10

    init() {
        load()
    }

    func add(_ url: URL) {
        recentURLs.removeAll { $0 == url }
        recentURLs.insert(url, at: 0)
        recentURLs = Array(recentURLs.prefix(limit))
        persist()
    }

    func clearMissingFiles() {
        recentURLs.removeAll { !FileManager.default.fileExists(atPath: $0.path) }
        persist()
    }

    private func load() {
        guard let stored = defaults.array(forKey: key) as? [String] else { return }
        recentURLs = stored.map(URL.init(fileURLWithPath:))
        clearMissingFiles()
    }

    private func persist() {
        defaults.set(recentURLs.map(\.path), forKey: key)
    }
}
