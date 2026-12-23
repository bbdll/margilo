import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func drawIcon(size: Int) -> CGImage? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    let s = CGFloat(size)
    context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: s, height: s))

    context.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.setLineWidth(max(1, s * 0.035))
    context.setLineCap(.square)

    let marginX = s * 0.30
    context.move(to: CGPoint(x: marginX, y: s * 0.22))
    context.addLine(to: CGPoint(x: marginX, y: s * 0.78))
    context.strokePath()

    let note = CGRect(x: s * 0.40, y: s * 0.34, width: s * 0.32, height: s * 0.32)
    context.setLineWidth(max(1, s * 0.028))
    context.stroke(note)

    context.setLineWidth(max(1, s * 0.03))
    context.move(to: CGPoint(x: note.minX + note.width * 0.22, y: note.midY - note.height * 0.02))
    context.addLine(to: CGPoint(x: note.minX + note.width * 0.42, y: note.minY + note.height * 0.28))
    context.addLine(to: CGPoint(x: note.minX + note.width * 0.78, y: note.minY + note.height * 0.70))
    context.strokePath()

    return context.makeImage()
}

func writePNG(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fputs("Could not write \(url.path)\n", stderr)
        exit(1)
    }
    CGImageDestinationAddImage(destination, image, nil)
    if !CGImageDestinationFinalize(destination) {
        fputs("Could not finalize \(url.path)\n", stderr)
        exit(1)
    }
}

let output = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset")
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("diana.k@example.org", 32),
    ("icon_32x32.png", 32),
    ("ivan.p@example.net", 64),
    ("icon_128x128.png", 128),
    ("uma.s@example.org", 256),
    ("icon_256x256.png", 256),
    ("wendy.h@example.net", 512),
    ("icon_512x512.png", 512),
    ("walt.e@example.net", 1024)
]

for (name, size) in sizes {
    guard let image = drawIcon(size: size) else {
        fputs("Could not draw icon at \(size)\n", stderr)
        exit(1)
    }
    writePNG(image, to: output.appendingPathComponent(name))
}
