import AppKit

let dir = URL(fileURLWithPath: ".build/Ray.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
let logo = NSImage(contentsOfFile: "Resources/Ray.png")!
for size in [16, 32, 128, 256, 512] {
  for scale in 1...2 {
    let n = size * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(n) / 100, y: CGFloat(n) / 100)
    let tile = NSBezierPath(
      roundedRect: NSRect(x: 8, y: 8, width: 84, height: 84), xRadius: 19, yRadius: 19)
    NSGradient(
      starting: NSColor(srgbRed: 0.13, green: 0.32, blue: 0.8, alpha: 1),
      ending: NSColor(srgbRed: 0.02, green: 0.045, blue: 0.18, alpha: 1))!.draw(
        in: tile, angle: -66)
    logo.draw(in: NSRect(x: 11, y: 11, width: 78, height: 78))
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(
      to: dir.appendingPathComponent(name))
  }
}
