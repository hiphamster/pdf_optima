import Foundation

@MainActor
final class SettingsStore {
    private let defaults = UserDefaults.standard
    private let key = "PDFOptimizer.optimizationSettings"

    func load() -> OptimizationSettings {
        guard
            let data = defaults.data(forKey: key),
            let settings = try? JSONDecoder().decode(OptimizationSettings.self, from: data)
        else {
            return .balanced
        }

        return settings
    }

    func save(_ settings: OptimizationSettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
