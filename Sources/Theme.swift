import AppKit

enum Theme {
    static let canvas = NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
    static let pane = NSColor(srgbRed: 12 / 255, green: 12 / 255, blue: 12 / 255, alpha: 1)
    static let selection = NSColor(srgbRed: 25 / 255, green: 25 / 255, blue: 25 / 255, alpha: 1)
    static let hairline = NSColor(srgbRed: 50 / 255, green: 50 / 255, blue: 50 / 255, alpha: 1)
    static let primary = NSColor.white
    static let secondary = NSColor(srgbRed: 164 / 255, green: 164 / 255, blue: 164 / 255, alpha: 1)
    static let dim = NSColor(srgbRed: 164 / 255, green: 164 / 255, blue: 164 / 255, alpha: 0.55)

    static let space4: CGFloat = 4
    static let space8: CGFloat = 8
    static let space12: CGFloat = 12
    static let space16: CGFloat = 16
    static let space24: CGFloat = 24
    static let space32: CGFloat = 32
    static let space48: CGFloat = 48

    static let reviewDuration: TimeInterval = 0.14
    static let uiDuration: TimeInterval = 0.16

    static func projectNameFont() -> NSFont {
        NSFont.systemFont(ofSize: 22, weight: .semibold)
    }

    static func noteFont() -> NSFont {
        NSFont.systemFont(ofSize: 15, weight: .regular)
    }

    static func roundFont() -> NSFont {
        NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    }

    static func roundFontMedium() -> NSFont {
        NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
    }

    static func labelFont() -> NSFont {
        NSFont.systemFont(ofSize: 11, weight: .medium)
    }

    static func bodyFont() -> NSFont {
        NSFont.systemFont(ofSize: 13, weight: .regular)
    }

    static func titleFont() -> NSFont {
        NSFont.systemFont(ofSize: 13, weight: .semibold)
    }

    static func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }

    static func smallCaps(_ text: String) -> NSAttributedString {
        let font = NSFont.systemFont(ofSize: 11, weight: .medium)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: secondary,
            .kern: 1.1
        ]
        return NSAttributedString(string: text.uppercased(), attributes: attributes)
    }

    static func hairlineWidth(for view: NSView) -> CGFloat {
        let scale = view.window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        return 1 / scale
    }

    static var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    static func animate(_ duration: TimeInterval = uiDuration, _ changes: @escaping () -> Void) {
        if reduceMotion {
            changes()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            changes()
        }
    }
}

enum Grain {
    static let image: NSImage = make(size: 128, alpha: 0.07)

    static func make(size: Int, alpha: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        NSColor.clear.setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill()
        var seed: UInt64 = 0x9E3779B97F4A7C15
        for y in 0..<size {
            for x in 0..<size {
                seed = seed &* 6364136223846793005 &+ 1
                let n = CGFloat((seed >> 33) & 0xFF) / 255
                if n > 0.62 {
                    NSColor(white: 1, alpha: alpha * n).setFill()
                    NSRect(x: x, y: y, width: 1, height: 1).fill()
                } else if n < 0.08 {
                    NSColor(white: 0, alpha: alpha * 0.8).setFill()
                    NSRect(x: x, y: y, width: 1, height: 1).fill()
                }
            }
        }
        image.unlockFocus()
        return image
    }

    static func draw(in rect: NSRect, alpha: CGFloat = 0.35) {
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: alpha)
    }
}
