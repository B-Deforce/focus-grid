import AppKit
import Foundation


func render(size: Int) throws -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    let scale = CGFloat(size) / 512
    context.scaleBy(x: scale, y: scale)

    let plate = NSBezierPath(roundedRect: NSRect(x: 46, y: 46, width: 420, height: 420),
                             xRadius: 99, yRadius: 99)
    let top = NSColor(srgbRed: 0.106, green: 0.17, blue: 0.13, alpha: 1)
    let bottom = NSColor(srgbRed: 0.05, green: 0.08, blue: 0.065, alpha: 1)
    NSGradient(starting: top, ending: bottom)!.draw(in: plate, angle: -90)
    NSColor.white.withAlphaComponent(0.13).setStroke()
    plate.lineWidth = 3
    plate.stroke()

    let palette = [
        NSColor(srgbRed: 0.19, green: 0.26, blue: 0.21, alpha: 1),
        NSColor(srgbRed: 0.20, green: 0.60, blue: 0.34, alpha: 1),
        NSColor(srgbRed: 0.37, green: 0.79, blue: 0.49, alpha: 1),
        NSColor(srgbRed: 0.62, green: 0.96, blue: 0.71, alpha: 1)
    ]
    let pattern = [[0, 1, 2], [1, 3, 0], [2, 0, 0]]
    for (row, cells) in pattern.enumerated() {
        for (column, tone) in cells.enumerated() {
            let frame = NSRect(x: 128 + 90 * column, y: 128 + 90 * (2 - row), width: 76, height: 76)
            palette[tone].setFill()
            NSBezierPath(roundedRect: frame, xRadius: 17, yRadius: 17).fill()
        }
    }
    context.flush()
    return bitmap.representation(using: .png, properties: [:])!
}

func sizeBytes(_ size: Int) -> Data {
    var value = UInt32(size).bigEndian
    return withUnsafeBytes(of: &value) { Data($0) }
}

let representations = [
    ("icp4", 16), ("icp5", 32), ("icp6", 64), ("ic07", 128),
    ("ic08", 256), ("ic09", 512), ("ic10", 1024)
]
var contents = Data()
for (type, size) in representations {
    let png = try render(size: size)
    contents.append(Data(type.utf8))
    contents.append(sizeBytes(png.count + 8))
    contents.append(png)
}
var icon = Data("icns".utf8)
icon.append(sizeBytes(contents.count + 8))
icon.append(contents)
try icon.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
