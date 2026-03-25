import SwiftUI

struct ResultsSummaryView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Results")
                .font(.headline)

            if viewModel.hasResults {
                let totalSaved = max(0, viewModel.totalOriginalSize - viewModel.totalOptimizedSize)
                let reduction = viewModel.totalOriginalSize > 0
                    ? Double(totalSaved) / Double(viewModel.totalOriginalSize)
                    : 0

                HStack(spacing: 24) {
                    stat(title: "New size", value: ByteCountFormatter.string(fromByteCount: viewModel.totalOptimizedSize, countStyle: .file))
                    stat(title: "Reduction", value: "\(Int(reduction * 100))%")
                    stat(title: "Saved", value: ByteCountFormatter.string(fromByteCount: totalSaved, countStyle: .file))
                }

                ProgressView(value: min(max(reduction, 0), 1))
                    .tint(.green)
            } else {
                Text("Final size, percent reduction, and bytes saved appear here after optimization.")
                    .foregroundStyle(.secondary)
            }

            if let message = viewModel.lastErrorMessage {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.red)
            } else {
                Text(viewModel.statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .background(Color(NSColor.controlBackgroundColor))
    }

    private func stat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
        }
    }
}
