import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showAdvanced = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Compression")
                .font(.headline)

            Picker("Preset", selection: Binding(
                get: { viewModel.settings.preset },
                set: { newValue in
                    if newValue == .advanced {
                        viewModel.settings.preset = .advanced
                        viewModel.persistSettings()
                        showAdvanced = true
                    } else {
                        viewModel.applyPreset(newValue)
                    }
                }
            )) {
                ForEach(CompressionPreset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            .pickerStyle(.segmented)

            Text(viewModel.settings.preset.detail)
                .font(.caption)
                .foregroundStyle(.secondary)

            DisclosureGroup("Advanced settings", isExpanded: $showAdvanced) {
                VStack(alignment: .leading, spacing: 14) {
                    labeledSlider(
                        title: "Image downsampling",
                        value: Binding(
                            get: { viewModel.settings.downsampleDPI },
                            set: { viewModel.settings.downsampleDPI = $0; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                        ),
                        range: 72...240,
                        format: { "\(Int($0)) DPI" }
                    )

                    labeledSlider(
                        title: "JPEG quality",
                        value: Binding(
                            get: { viewModel.settings.jpegQuality },
                            set: { viewModel.settings.jpegQuality = $0; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                        ),
                        range: 0.2...1.0,
                        format: { "\(Int($0 * 100))%" }
                    )

                    Toggle("Convert page output to grayscale", isOn: Binding(
                        get: { viewModel.settings.convertToGrayscale },
                        set: { viewModel.settings.convertToGrayscale = $0; if $0 { viewModel.settings.convertToMonochrome = false }; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                    ))

                    Toggle("Convert page output to monochrome", isOn: Binding(
                        get: { viewModel.settings.convertToMonochrome },
                        set: { viewModel.settings.convertToMonochrome = $0; if $0 { viewModel.settings.convertToGrayscale = false }; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                    ))

                    Toggle("Remove embedded metadata", isOn: Binding(
                        get: { viewModel.settings.removeMetadata },
                        set: { viewModel.settings.removeMetadata = $0; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                    ))

                    Toggle("Flatten annotations when redrawing", isOn: Binding(
                        get: { viewModel.settings.flattenAnnotations },
                        set: { viewModel.settings.flattenAnnotations = $0; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                    ))

                    Toggle("Discard thumbnails and unused objects", isOn: Binding(
                        get: { viewModel.settings.discardThumbnails },
                        set: { viewModel.settings.discardThumbnails = $0; viewModel.settings.preset = .advanced; viewModel.persistSettings() }
                    ))

                    Text("Advanced optimization uses a redraw pipeline because native PDF APIs do not expose full selective image recompression for existing PDFs. Annotation flattening and object cleanup are best-effort outcomes of rebuilding the document.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)
            }

            Divider()

            Picker("Export", selection: $viewModel.exportMode) {
                ForEach(AppViewModel.ExportMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.menu)

            HStack {
                Button("Optimize") {
                    viewModel.optimizeAll()
                }
                .keyboardShortcut("r", modifiers: [.command])
                .disabled(!viewModel.canOptimize)

                Button("Export Results") {
                    viewModel.exportOptimizedFiles()
                }
                .keyboardShortcut("e", modifiers: [.command])
                .disabled(!viewModel.hasResults || viewModel.isExporting)
            }
        }
        .padding(20)
    }

    private func labeledSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        format: @escaping (Double) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value.wrappedValue))
                    .foregroundStyle(.secondary)
            }

            Slider(value: value, in: range)
        }
    }
}
