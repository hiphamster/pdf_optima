import SwiftUI

@main
struct PDFOptimizerApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .preferredColorScheme(nil)
        }
        .commands {
            AppCommands(viewModel: viewModel)
        }
    }
}
