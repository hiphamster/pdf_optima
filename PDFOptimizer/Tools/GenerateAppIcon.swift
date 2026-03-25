import AppKit
import Foundation

let outputDirectory = URL(fileURLWithPath: "/Users/alex/src/pdf_optima/PDFOptimizer/PDFOptimizer/Resources/Assets.xcassets/AppIcon.appiconset")
let baseSize: CGFloat = 1024

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(baseSize),
    pixelsHigh: Int(baseSize),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fatalError("Unable to allocate app icon bitmap.")
}

rep.size = NSSize(width: baseSize, height: baseSize)

NSGraphicsContext.saveGraphicsState()
defer { NSGraphicsContext.restoreGraphicsState() }

guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
    fatalError("Unable to create graphics context.")
}

NSGraphicsContext.current = context

let canvas = NSRect(x: 0, y: 0, width: baseSize, height: baseSize)
let cardRect = canvas.insetBy(dx: 92, dy: 92)
let cornerRadius: CGFloat = 220

let gradient = NSGradient(colorsAndLocations:
    (NSColor(calibratedRed: 0.15, green: 0.22, blue: 0.38, alpha: 1.0), 0.0),
    (NSColor(calibratedRed: 0.08, green: 0.53, blue: 0.63, alpha: 1.0), 0.55),
    (NSColor(calibratedRed: 0.79, green: 0.92, blue: 0.88, alpha: 1.0), 1.0)
)!

let shadow = NSShadow()
shadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.18)
shadow.shadowBlurRadius = 28
shadow.shadowOffset = NSSize(width: 0, height: -10)
shadow.set()

let roundedRect = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)
gradient.draw(in: roundedRect, angle: 90)

NSColor(calibratedWhite: 1.0, alpha: 0.20).setStroke()
roundedRect.lineWidth = 6
roundedRect.stroke()

let innerRect = cardRect.insetBy(dx: 36, dy: 36)
let innerPath = NSBezierPath(roundedRect: innerRect, xRadius: 180, yRadius: 180)
NSColor(calibratedWhite: 1.0, alpha: 0.07).setFill()
innerPath.fill()

let textShadow = NSShadow()
textShadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.16)
textShadow.shadowBlurRadius = 12
textShadow.shadowOffset = NSSize(width: 0, height: -6)

let pdfText = "PDF" as NSString
let oText = "o" as NSString
let pdfFont = NSFont.systemFont(ofSize: 270, weight: .black)
let oFont = NSFont.systemFont(ofSize: 230, weight: .black)

let pdfAttributes: [NSAttributedString.Key: Any] = [
    .font: pdfFont,
    .foregroundColor: NSColor(calibratedRed: 0.90, green: 0.22, blue: 0.22, alpha: 1.0),
    .shadow: textShadow
]

let oAttributes: [NSAttributedString.Key: Any] = [
    .font: oFont,
    .foregroundColor: NSColor.white,
    .shadow: textShadow
]

let pdfSize = pdfText.size(withAttributes: pdfAttributes)
let oSize = oText.size(withAttributes: oAttributes)
let totalWidth = pdfSize.width + oSize.width - 8
let baselineY = canvas.midY - max(pdfSize.height, oSize.height) / 2 + 36
let startX = canvas.midX - totalWidth / 2

let pdfRect = NSRect(
    x: startX,
    y: baselineY,
    width: pdfSize.width,
    height: pdfSize.height
)

let oRect = NSRect(
    x: pdfRect.maxX - 8,
    y: baselineY + 22,
    width: oSize.width,
    height: oSize.height
)

pdfText.draw(in: pdfRect, withAttributes: pdfAttributes)
oText.draw(in: oRect, withAttributes: oAttributes)

let accent = NSBezierPath()
accent.move(to: NSPoint(x: cardRect.minX + 160, y: cardRect.minY + 180))
accent.curve(
    to: NSPoint(x: cardRect.maxX - 160, y: cardRect.minY + 180),
    controlPoint1: NSPoint(x: cardRect.minX + 340, y: cardRect.minY + 110),
    controlPoint2: NSPoint(x: cardRect.maxX - 340, y: cardRect.minY + 250)
)
NSColor(calibratedWhite: 1.0, alpha: 0.22).setStroke()
accent.lineWidth = 14
accent.lineCapStyle = .round
accent.stroke()

let outputURL = outputDirectory.appendingPathComponent("AppIcon-1024.png")
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fatalError("Unable to encode base icon.")
}

try pngData.write(to: outputURL)
print(outputURL.path)
