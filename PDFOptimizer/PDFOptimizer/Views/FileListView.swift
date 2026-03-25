import SwiftUI

struct FileListView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        List(selection: $viewModel.selectedFileID) {
            ForEach(viewModel.files) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.fileName)
                        .font(.headline)
                        .lineLimit(1)

                    Text("\(ByteCountFormatter.string(fromByteCount: item.originalSize, countStyle: .file)) • \(item.pageCount) page\(item.pageCount == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    stateView(item.processingState)
                }
                .padding(.vertical, 4)
                .tag(item.id)
            }
            .onDelete(perform: viewModel.removeFiles)
        }
        .listStyle(.sidebar)
    }

    @ViewBuilder
    private func stateView(_ state: ProcessingState) -> some View {
        switch state {
        case .idle:
            Text("Ready")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .queued:
            Text("Queued")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .optimizing(let progress):
            ProgressView(value: progress)
                .progressViewStyle(.linear)
        case .completed:
            Text("Optimized")
                .font(.caption)
                .foregroundStyle(.green)
        case .failed(let message):
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
                .lineLimit(2)
        }
    }
}
