// Draws Basket's app icon variants (light, dark, tinted) at 1024×1024.
// Usage: swiftc scripts/icon/make-icon.swift -o /tmp/make-icon && /tmp/make-icon <AppIcon.appiconset dir>
import AppKit

let size = 1024
let dir = CommandLine.arguments[1]
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!

func render(background: CGColor?, symbolColor: NSColor, file: String) {
    let alpha: CGImageAlphaInfo = background == nil ? .premultipliedLast : .noneSkipLast
    guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                              space: srgb, bitmapInfo: alpha.rawValue) else { fatalError("context") }
    if let background {
        ctx.setFillColor(background)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
    }
    let config = NSImage.SymbolConfiguration(pointSize: 460, weight: .regular)
        .applying(NSImage.SymbolConfiguration(paletteColors: [symbolColor]))
    guard let symbol = NSImage(systemSymbolName: "basket.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(config) else { fatalError("symbol") }
    var rect = CGRect(origin: .zero, size: symbol.size)
    guard let cg = symbol.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { fatalError("cg") }
    let w = CGFloat(cg.width), h = CGFloat(cg.height)
    let scale = min(640 / w, 640 / h)
    ctx.draw(cg, in: CGRect(x: (CGFloat(size) - w * scale) / 2, y: (CGFloat(size) - h * scale) / 2,
                            width: w * scale, height: h * scale))
    guard let image = ctx.makeImage(),
          let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { fatalError("png") }
    try! png.write(to: URL(fileURLWithPath: "\(dir)/\(file)"))
}

let cream = CGColor(srgbRed: 0xFA / 255, green: 0xEF / 255, blue: 0xE6 / 255, alpha: 1)
let terracotta = NSColor(srgbRed: 0xC8 / 255, green: 0x66 / 255, blue: 0x4E / 255, alpha: 1)
let warmCoral = NSColor(srgbRed: 0xE8 / 255, green: 0x80 / 255, blue: 0x6A / 255, alpha: 1)

render(background: cream, symbolColor: terracotta, file: "AppIcon.png")
// Dark: transparent background, the system supplies the dark backdrop.
render(background: nil, symbolColor: warmCoral, file: "AppIcon-Dark.png")
// Tinted: greyscale artwork the system tints.
render(background: nil, symbolColor: NSColor(white: 0.92, alpha: 1), file: "AppIcon-Tinted.png")
