// Draws the app icon into an .iconset folder: swift make_icon.swift <folder>
import AppKit

let folder = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

/// Draws on a 1024 x 1024 canvas, origin bottom-left.
func drawIcon() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                            xRadius: 186, yRadius: 186)
    NSGradient(starting: color(0x0B1020), ending: color(0x27345C))!.draw(in: tile, angle: 90)

    // Controller body: a wide top with two rounded grips.
    let body = NSBezierPath()
    body.move(to: NSPoint(x: 350, y: 650))
    body.line(to: NSPoint(x: 674, y: 650))
    body.curve(to: NSPoint(x: 828, y: 500),
               controlPoint1: NSPoint(x: 770, y: 650), controlPoint2: NSPoint(x: 808, y: 590))
    body.curve(to: NSPoint(x: 810, y: 270),
               controlPoint1: NSPoint(x: 862, y: 370), controlPoint2: NSPoint(x: 868, y: 292))
    body.curve(to: NSPoint(x: 646, y: 362),
               controlPoint1: NSPoint(x: 742, y: 244), controlPoint2: NSPoint(x: 704, y: 334))
    body.line(to: NSPoint(x: 378, y: 362))
    body.curve(to: NSPoint(x: 214, y: 270),
               controlPoint1: NSPoint(x: 320, y: 334), controlPoint2: NSPoint(x: 282, y: 244))
    body.curve(to: NSPoint(x: 196, y: 500),
               controlPoint1: NSPoint(x: 156, y: 292), controlPoint2: NSPoint(x: 162, y: 370))
    body.curve(to: NSPoint(x: 350, y: 650),
               controlPoint1: NSPoint(x: 216, y: 590), controlPoint2: NSPoint(x: 254, y: 650))
    body.close()
    NSGradient(starting: color(0x1FB85C), ending: color(0x6CF29A))!.draw(in: body, angle: 90)

    // D-pad and buttons.
    color(0x0B1020).setFill()
    NSBezierPath(roundedRect: NSRect(x: 292, y: 486, width: 136, height: 46),
                 xRadius: 12, yRadius: 12).fill()
    NSBezierPath(roundedRect: NSRect(x: 337, y: 441, width: 46, height: 136),
                 xRadius: 12, yRadius: 12).fill()
    for (x, y) in [(664, 561), (664, 457), (612, 509), (716, 509)] {
        NSBezierPath(ovalIn: NSRect(x: x - 28, y: y - 28, width: 56, height: 56)).fill()
    }

    // Lightning bolt: "force".
    let bolt = NSBezierPath()
    bolt.move(to: NSPoint(x: 560, y: 840))
    for (x, y) in [(428, 628), (503, 628), (458, 440), (604, 676), (523, 676)] {
        bolt.line(to: NSPoint(x: x, y: y))
    }
    bolt.close()
    color(0x0B1020).setStroke()
    bolt.lineWidth = 34
    bolt.lineJoinStyle = .round
    bolt.stroke()
    color(0xFFD23F).setFill()
    bolt.fill()
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        drawIcon()
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        let file = "\(folder)/icon_\(points)x\(points)\(suffix).png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
    }
}
