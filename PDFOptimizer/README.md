# PDF Optimizer

PDF Optimizer is a native macOS SwiftUI app for reducing PDF size with a clean, Apple-style interface. It focuses on real size reduction for image-heavy PDFs while keeping output readable in Preview and common PDF readers.

## Features

- Native macOS app built with Swift and SwiftUI
- Drag and drop, file picker, and a lightweight Open Recent menu
- Four compression presets plus advanced manual controls
- Batch optimization with per-file progress and error handling
- Side-by-side original and optimized preview using PDFKit
- Export as a new file, overwrite after confirmation, or write all results to a chosen folder
- Last-used settings persisted with `UserDefaults`

## Project Structure

```text
PDFOptimizer/
  PDFOptimizer.xcodeproj/
  PDFOptimizer/
    App/
    Models/
    Services/
    ViewModels/
    Views/
    Resources/
```

## Build

1. Open [PDFOptimizer.xcodeproj](/Users/alex/src/pdf_optima/PDFOptimizer/PDFOptimizer.xcodeproj) in Xcode 15 or newer.
2. Select the `PDFOptimizer` scheme.
3. Build and run on macOS 14 or newer.

If your machine is currently pointed at Command Line Tools only, switch the active developer directory to a full Xcode install before building.

## How Compression Works

This MVP uses a redraw pipeline:

1. Each PDF page is rendered at a target DPI.
2. The rendered page image is re-encoded as JPEG, or TIFF for monochrome mode.
3. A new standards-compliant PDF is rebuilt from those compressed page images.

This reliably reduces size for scanned and image-heavy PDFs, which is the most common case where dramatic file reduction is needed.

## Native API Limitations

Apple’s native PDF APIs do not provide a fully supported high-level way to selectively walk every embedded image object in an arbitrary PDF, recompress only those images, and preserve all original vector operators perfectly. Because of that:

- This implementation prioritizes a working and dependable compression path over partial no-op “optimization”.
- Vector text and vector artwork may be rasterized in the optimized output.
- Metadata removal and object cleanup are best-effort side effects of rebuilding the document rather than a byte-for-byte object graph rewrite.
- Annotation flattening is approximated by page redraw; live annotations are not preserved as editable annotations in the optimized copy.

## App Icon Placeholder

The asset catalog includes an empty app icon set. Replace the entries in:

- [Contents.json](/Users/alex/src/pdf_optima/PDFOptimizer/PDFOptimizer/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json)

with real PNG assets at Apple’s standard macOS icon sizes.
