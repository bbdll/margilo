import AppKit

protocol RoundSelectorViewDelegate: AnyObject {
    func roundSelector(_ selector: RoundSelectorView, didSelect index: Int)
}

final class RoundSelectorView: NSView {
    weak var delegate: RoundSelectorViewDelegate?
    var rounds: [Round] = [] {
        didSet {
            needsDisplay = true
            scrollSelectedIntoView()
        }
    }
    var selectedIndex: Int = 0 {
        didSet {
            needsDisplay = true
            scrollSelectedIntoView()
        }
    }
    var currentIndex: Int = 0 {
        didSet { needsDisplay = true }
    }
    var openCount: Int = 0 {
        didSet { needsDisplay = true }
    }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    private let minStep: CGFloat = 92
    private let insetX: CGFloat = 52
    private var scrollOffset: CGFloat = 0

    override func draw(_ dirtyRect: NSRect) {
        Theme.pane.setFill()
        bounds.fill()

        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: bounds).addClip()
        drawStipple()
        NSGraphicsContext.restoreGraphicsState()

        Theme.hairline.setFill()
        let hair = Theme.hairlineWidth(for: self)
        NSRect(x: 0, y: bounds.maxY - hair, width: bounds.width, height: hair).fill()

        guard !rounds.isEmpty else { return }

        let layout = markerLayout()
        let countText = NSAttributedString(
            string: String(format: "%02d open", openCount),
            attributes: [
                .font: Theme.roundFont(),
                .foregroundColor: Theme.secondary
            ]
        )
        let countSize = countText.size()
        countText.draw(at: NSPoint(x: bounds.width - 20 - countSize.width, y: 8))

        NSGraphicsContext.saveGraphicsState()
        let clip = NSRect(x: 12, y: 0, width: bounds.width - 24, height: bounds.height)
        NSBezierPath(rect: clip).addClip()
        NSGraphicsContext.current?.cgContext.translateBy(x: -scrollOffset, y: 0)

        let marker: CGFloat = 8
        let lineY: CGFloat = 26

        if rounds.count > 1 {
            Theme.secondary.withAlphaComponent(0.55).setStroke()
            let rule = NSBezierPath()
            rule.lineWidth = 1
            let start = align(layout.left + marker / 2)
            let end = align(layout.left + CGFloat(rounds.count - 1) * layout.step + marker / 2)
            rule.move(to: NSPoint(x: start, y: align(lineY + marker / 2)))
            rule.line(to: NSPoint(x: end, y: align(lineY + marker / 2)))
            rule.stroke()
        }

        for (index, round) in rounds.enumerated() {
            let x = align(layout.left + CGFloat(index) * layout.step)
            let square = NSRect(x: x, y: align(lineY), width: marker, height: marker)
            let isCurrent = index == currentIndex
            let isSelected = index == selectedIndex

            if isCurrent {
                Theme.primary.setFill()
                square.fill()
            } else {
                Theme.pane.setFill()
                square.fill()
                Theme.primary.setStroke()
                let outline = NSBezierPath(rect: square.insetBy(dx: 0.5, dy: 0.5))
                outline.lineWidth = 1
                outline.stroke()
            }

            if isSelected && !isCurrent {
                Theme.primary.setStroke()
                let ring = NSBezierPath(rect: square.insetBy(dx: -3, dy: -3))
                ring.lineWidth = 1
                ring.stroke()
            }

            let color = isSelected ? Theme.primary : Theme.secondary
            let text = NSAttributedString(
                string: round.label,
                attributes: [
                    .font: Theme.roundFont(),
                    .foregroundColor: color
                ]
            )
            let size = text.size()
            var textX = x + marker / 2 - size.width / 2
            textX = min(max(textX, 20), layout.contentWidth - size.width - 20)
            text.draw(at: NSPoint(x: textX, y: 46))
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawStipple() {
        var seed: UInt64 = 0xD1B54A32D192ED03
        let width = Int(bounds.width)
        let height = Int(bounds.height)
        guard width > 0, height > 0 else { return }
        let dots = max(1, width * height / 48)
        for _ in 0..<dots {
            seed = seed &* 2862933555777941757 &+ 3037000493
            let x = CGFloat(seed % UInt64(width))
            seed = seed &* 2862933555777941757 &+ 3037000493
            let y = CGFloat(seed % UInt64(height))
            NSColor(white: 1, alpha: 0.045).setFill()
            NSRect(x: x, y: y, width: 1, height: 1).fill()
        }
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        guard let index = index(at: point) else { return }
        delegate?.roundSelector(self, didSelect: index)
    }

    override func scrollWheel(with event: NSEvent) {
        let layout = markerLayout()
        let maxOffset = max(0, layout.contentWidth - bounds.width)
        let delta = abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
        scrollOffset = min(max(scrollOffset - delta, 0), maxOffset)
        needsDisplay = true
    }

    private func index(at point: NSPoint) -> Int? {
        guard !rounds.isEmpty else { return nil }
        let layout = markerLayout()
        let localX = point.x + scrollOffset
        var best = 0
        var bestDistance = CGFloat.greatestFiniteMagnitude
        for index in 0..<rounds.count {
            let x = layout.left + CGFloat(index) * layout.step + 4
            let distance = abs(localX - x)
            if distance < bestDistance {
                bestDistance = distance
                best = index
            }
        }
        return bestDistance < max(36, layout.step / 2) ? best : nil
    }

    private struct MarkerLayout {
        var left: CGFloat
        var step: CGFloat
        var contentWidth: CGFloat
    }

    private func markerLayout() -> MarkerLayout {
        let count = max(rounds.count, 1)
        let spread = max(bounds.width - insetX * 2 - 88, 1)
        let step = count == 1 ? 0 : max(minStep, spread / CGFloat(count - 1))
        let contentWidth = count == 1 ? bounds.width : insetX + CGFloat(count - 1) * step + insetX + 88
        return MarkerLayout(left: insetX, step: step, contentWidth: max(contentWidth, bounds.width))
    }

    private func scrollSelectedIntoView() {
        guard bounds.width > 0, rounds.indices.contains(selectedIndex) else { return }
        let layout = markerLayout()
        let x = layout.left + CGFloat(selectedIndex) * layout.step
        let margin: CGFloat = 48
        if x - scrollOffset < margin {
            scrollOffset = max(0, x - margin)
        }
        let maxOffset = max(0, layout.contentWidth - bounds.width)
        if x - scrollOffset > bounds.width - margin - 80 {
            scrollOffset = min(maxOffset, x - bounds.width + margin + 80)
        }
        scrollOffset = min(max(scrollOffset, 0), maxOffset)
    }

    private func align(_ value: CGFloat) -> CGFloat {
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
        return (value * scale).rounded() / scale
    }
}
