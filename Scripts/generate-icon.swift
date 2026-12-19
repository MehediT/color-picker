import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: generate-icon.swift <output-iconset-dir>\n", stderr)
    exit(1)
}

let outputDir = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let iconSpecs: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

func renderIcon(pixels: Int) -> Data? {
    let size = CGFloat(pixels)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let inset = size * 0.08
    let rect = NSRect(x: inset, y: inset, width: size - (inset * 2), height: size - (inset * 2))
    let cornerRadius = rect.width * 0.22
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)

    if let gradient = NSGradient(colors: [
        NSColor(srgbRed: 0.14, green: 0.15, blue: 0.19, alpha: 1.0),
        NSColor(srgbRed: 0.09, green: 0.10, blue: 0.13, alpha: 1.0),
    ]) {
        gradient.draw(in: bgPath, angle: -90)
    }

    let ringInset = size * 0.23
    let ringRect = NSRect(
        x: ringInset,
        y: ringInset,
        width: size - (ringInset * 2),
        height: size - (ringInset * 2)
    )
    let center = NSPoint(x: size / 2, y: size / 2)
    let radius = ringRect.width / 2
    let segments = 120
    let strokeWidth = max(size * 0.085, 1.5)

    for index in 0..<segments {
        let startFraction = CGFloat(index) / CGFloat(segments)
        let endFraction = CGFloat(index + 1) / CGFloat(segments)
        let arc = NSBezierPath()
        arc.appendArc(
            withCenter: center,
            radius: radius,
            startAngle: startFraction * 360.0,
            endAngle: (endFraction * 360.0) + 1.2
        )
        arc.lineWidth = strokeWidth
        arc.lineCapStyle = .butt
        NSColor(hue: startFraction, saturation: 0.85, brightness: 0.96, alpha: 1.0).setStroke()
        arc.stroke()
    }

    if let symbol = NSImage(systemSymbolName: "eyedropper.halffull", accessibilityDescription: nil) {
        let symbolConfig = NSImage.SymbolConfiguration(pointSize: size * 0.30, weight: .semibold)
            .applying(.init(paletteColors: [.white]))
        if let configured = symbol.withSymbolConfiguration(symbolConfig) {
            let symbolSize = configured.size
            let drawRect = NSRect(
                x: (size - symbolSize.width) / 2,
                y: (size - symbolSize.height) / 2,
                width: symbolSize.width,
                height: symbolSize.height
            )
            configured.draw(in: drawRect)
        }
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for spec in iconSpecs {
    guard let pngData = renderIcon(pixels: spec.pixels) else {
        fputs("Failed to render \(spec.name)\n", stderr)
        exit(1)
    }
    try pngData.write(to: outputDir.appendingPathComponent(spec.name))
}
