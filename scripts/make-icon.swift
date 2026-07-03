// Renders the MuteKey app icon at all sizes into an iconset directory.
// Run via scripts/make-icon.sh, not directly.
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/MuteKey.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func drawIcon(pixels: Int) -> NSImage {
    let s = CGFloat(pixels)
    let image = NSImage(size: NSSize(width: s, height: s))
    image.lockFocus()

    // macOS icon grid: content sits inside ~10% margins.
    let inset = s * 0.09
    let squircle = NSBezierPath(roundedRect: NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2),
                                xRadius: s * 0.2, yRadius: s * 0.2)
    NSColor(calibratedRed: 0.14, green: 0.14, blue: 0.15, alpha: 1).setFill()
    squircle.fill()

    // State ring, same desaturated green as the popover's live ring.
    let ringInset = s * 0.2
    let ring = NSBezierPath(ovalIn: NSRect(x: ringInset, y: ringInset, width: s - ringInset * 2, height: s - ringInset * 2))
    ring.lineWidth = s * 0.025
    NSColor(calibratedRed: 0.373, green: 0.620, blue: 0.455, alpha: 1).setStroke()
    ring.stroke()

    // SF Symbols mic, drawn white, centered.
    let config = NSImage.SymbolConfiguration(pointSize: s * 0.34, weight: .medium)
    if let mic = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil)?.withSymbolConfiguration(config) {
        let tinted = NSImage(size: mic.size, flipped: false) { rect in
            mic.draw(in: rect)
            NSColor.white.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        let micSize = tinted.size
        tinted.draw(in: NSRect(x: (s - micSize.width) / 2, y: (s - micSize.height) / 2,
                               width: micSize.width, height: micSize.height))
    }

    image.unlockFocus()
    return image
}

func writePNG(_ image: NSImage, pixels: Int, name: String) {
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff) else { return }
    rep.size = NSSize(width: pixels, height: pixels)
    guard let png = rep.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
}

for base in [16, 32, 128, 256, 512] {
    writePNG(drawIcon(pixels: base), pixels: base, name: "icon_\(base)x\(base)")
    writePNG(drawIcon(pixels: base * 2), pixels: base * 2, name: "icon_\(base)x\(base)@2x")
}
print("iconset written to \(outDir)")
