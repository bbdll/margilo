import AppKit

class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class HairlineView: NSView {
    var vertical = false

    override func draw(_ dirtyRect: NSRect) {
        Theme.hairline.setFill()
        bounds.fill()
    }
}

class GrainView: NSView {
    var fill: NSColor = Theme.canvas
    var grainAlpha: CGFloat = 0.28
    var acceptsKeys = false

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { acceptsKeys }

    override func draw(_ dirtyRect: NSRect) {
        fill.setFill()
        bounds.fill()
        Grain.draw(in: bounds, alpha: grainAlpha)
    }
}

enum StateMark {
    static let size: CGFloat = 9

    static func draw(_ state: NoteState, in rect: NSRect, color: NSColor = Theme.primary) {
        let box = rect.integral.insetBy(dx: 0.5, dy: 0.5)
        switch state {
        case .unchecked:
            color.setStroke()
            let path = NSBezierPath(rect: box)
            path.lineWidth = 1
            path.stroke()
        case .open:
            color.setFill()
            box.fill()
        case .fixed:
            color.setStroke()
            let path = NSBezierPath(rect: box)
            path.lineWidth = 1
            path.stroke()
            let check = NSBezierPath()
            let scale = max(box.width / 8, 1)
            check.lineWidth = 1.2 * scale
            check.lineCapStyle = .square
            check.move(to: NSPoint(x: box.minX + 1.6 * scale, y: box.midY + 0.2 * scale))
            check.line(to: NSPoint(x: box.minX + 3.4 * scale, y: box.maxY - 1.8 * scale))
            check.line(to: NSPoint(x: box.maxX - 1.5 * scale, y: box.minY + 1.8 * scale))
            check.stroke()
        }
    }
}

final class MargiloButton: NSButton {
    enum Kind {
        case primary
        case secondary
        case quiet
        case danger
    }

    var kind: Kind = .secondary {
        didSet { needsDisplay = true }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        bezelStyle = .regularSquare
        setButtonType(.momentaryChange)
        focusRingType = .none
        font = Theme.titleFont()
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        let size = attributedTitle.size()
        return NSSize(width: ceil(size.width) + 24, height: 28)
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: 3, yRadius: 3)
        switch kind {
        case .primary:
            Theme.primary.setFill()
            path.fill()
        case .secondary:
            Theme.selection.setFill()
            path.fill()
            Theme.hairline.setStroke()
            path.lineWidth = 1
            path.stroke()
        case .quiet:
            if isHighlighted {
                Theme.selection.setFill()
                path.fill()
            }
        case .danger:
            Theme.selection.setFill()
            path.fill()
            Theme.hairline.setStroke()
            path.lineWidth = 1
            path.stroke()
        }

        if window?.firstResponder === self {
            Theme.primary.setStroke()
            let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: 3, yRadius: 3)
            ring.lineWidth = 1
            ring.stroke()
        }

        let color: NSColor
        switch kind {
        case .primary:
            color = Theme.canvas
        case .danger:
            color = Theme.primary
        default:
            color = isEnabled ? Theme.primary : Theme.secondary
        }
        let title = NSAttributedString(
            string: self.title,
            attributes: [
                .font: font ?? Theme.titleFont(),
                .foregroundColor: color
            ]
        )
        let size = title.size()
        let point = NSPoint(
            x: (bounds.width - size.width) / 2,
            y: (bounds.height - size.height) / 2
        )
        title.draw(at: point)
    }

    override var acceptsFirstResponder: Bool { isEnabled }

    override func becomeFirstResponder() -> Bool {
        needsDisplay = true
        return super.becomeFirstResponder()
    }

    override func resignFirstResponder() -> Bool {
        needsDisplay = true
        return super.resignFirstResponder()
    }
}

final class MargiloField: NSTextField {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        isBezeled = false
        drawsBackground = true
        backgroundColor = Theme.selection
        textColor = Theme.primary
        font = Theme.noteFont()
        focusRingType = .none
        isEditable = true
        isSelectable = true
        cell?.wraps = false
        cell?.isScrollable = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.selection.setFill()
        bounds.fill()
        let focused = currentEditor() != nil || window?.firstResponder === self
        (focused ? Theme.primary : Theme.hairline).setStroke()
        let path = NSBezierPath(rect: bounds.insetBy(dx: 0.5, dy: 0.5))
        path.lineWidth = 1
        path.stroke()
        super.draw(dirtyRect)
    }

    override func textDidBeginEditing(_ notification: Notification) {
        super.textDidBeginEditing(notification)
        needsDisplay = true
    }

    override func textDidEndEditing(_ notification: Notification) {
        super.textDidEndEditing(notification)
        needsDisplay = true
    }
}

final class MargiloTextView: NSTextView {
    override func draw(_ dirtyRect: NSRect) {
        Theme.selection.setFill()
        bounds.fill()
        super.draw(dirtyRect)
    }
}

func makeLabel(_ text: String, font: NSFont, color: NSColor) -> NSTextField {
    let field = NSTextField(labelWithString: text)
    field.font = font
    field.textColor = color
    field.drawsBackground = false
    field.isBezeled = false
    field.isEditable = false
    field.lineBreakMode = .byTruncatingTail
    return field
}

func makeSectionLabel(_ text: String) -> NSTextField {
    let field = NSTextField(labelWithAttributedString: Theme.smallCaps(text))
    field.drawsBackground = false
    field.isBezeled = false
    field.isEditable = false
    return field
}

enum FixPromptResult {
    case save(String)
    case skip
    case cancel
}

func promptFixDescription() -> FixPromptResult {
    let alert = NSAlert()
    alert.messageText = "What changed"
    alert.informativeText = "Record the fix, or skip and still mark the note fixed."
    alert.alertStyle = .informational
    alert.addButton(withTitle: "Save")
    alert.addButton(withTitle: "Skip")
    alert.addButton(withTitle: "Cancel")
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
    field.placeholderString = "What changed on this proof"
    alert.accessoryView = field
    alert.window.initialFirstResponder = field
    switch alert.runModal() {
    case .alertFirstButtonReturn:
        return .save(field.stringValue)
    case .alertSecondButtonReturn:
        return .skip
    default:
        return .cancel
    }
}

func promptCarryForward(fromLabel: String, nextLabel: String, items: [CarryItem]) -> String? {
    let alert = NSAlert()
    alert.messageText = "Carry \(items.count) open notes into \(nextLabel)"
    alert.informativeText = "Unchecked notes count as unresolved. Fixed notes stay in \(fromLabel). Each unresolved note carries once."
    alert.alertStyle = .informational
    alert.addButton(withTitle: "Carry \(items.count) open notes")
    alert.addButton(withTitle: "Cancel")

    let listHeight = min(CGFloat(max(items.count, 1)) * 36 + 8, 180)
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 360, height: listHeight + 36))
    let scroll = NSScrollView(frame: NSRect(x: 0, y: 36, width: 360, height: listHeight))
    scroll.hasVerticalScroller = items.count > 5
    scroll.borderType = .lineBorder
    scroll.drawsBackground = true
    scroll.backgroundColor = NSColor(white: 0.08, alpha: 1)
    let document = FlippedView(frame: NSRect(x: 0, y: 0, width: 344, height: max(listHeight, CGFloat(items.count) * 36 + 8)))
    if items.isEmpty {
        let empty = NSTextField(labelWithString: "No open notes will carry.")
        empty.frame = NSRect(x: 8, y: 8, width: 328, height: 18)
        document.addSubview(empty)
    } else {
        for (index, item) in items.enumerated() {
            let location = NSTextField(labelWithString: item.location)
            location.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
            location.frame = NSRect(x: 8, y: CGFloat(index) * 36 + 2, width: 328, height: 14)
            let line = NSTextField(labelWithString: item.firstLine)
            line.font = NSFont.systemFont(ofSize: 12)
            line.lineBreakMode = .byTruncatingTail
            line.frame = NSRect(x: 8, y: CGFloat(index) * 36 + 16, width: 328, height: 16)
            document.addSubview(location)
            document.addSubview(line)
        }
    }
    scroll.documentView = document
    let field = NSTextField(frame: NSRect(x: 0, y: 4, width: 360, height: 24))
    field.stringValue = nextLabel
    field.placeholderString = "Next round label"
    container.addSubview(scroll)
    container.addSubview(field)
    alert.accessoryView = container
    alert.window.initialFirstResponder = field
    guard alert.runModal() == .alertFirstButtonReturn else { return nil }
    return field.stringValue
}

func promptText(title: String, message: String, defaultValue: String, confirm: String) -> String? {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = message
    alert.alertStyle = .informational
    alert.addButton(withTitle: confirm)
    alert.addButton(withTitle: "Cancel")
    let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
    field.stringValue = defaultValue
    alert.accessoryView = field
    alert.window.initialFirstResponder = field
    let response = alert.runModal()
    guard response == .alertFirstButtonReturn else { return nil }
    return field.stringValue
}

func confirmAction(title: String, message: String, confirm: String, destructive: Bool = false) -> Bool {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = message
    alert.alertStyle = destructive ? .warning : .informational
    alert.addButton(withTitle: confirm)
    alert.addButton(withTitle: "Cancel")
    return alert.runModal() == .alertFirstButtonReturn
}

func showError(_ message: String) {
    let alert = NSAlert()
    alert.messageText = "Could not complete that action"
    alert.informativeText = message
    alert.alertStyle = .warning
    alert.addButton(withTitle: "OK")
    alert.runModal()
}

final class ShortcutsSheet: NSViewController {
    override func loadView() {
        let root = GrainView(frame: NSRect(x: 0, y: 0, width: 460, height: 560))
        root.fill = Theme.pane
        view = root

        let title = makeLabel("Keyboard shortcuts", font: Theme.projectNameFont(), color: Theme.primary)
        title.frame = NSRect(x: 28, y: 24, width: 400, height: 28)
        root.addSubview(title)

        let rows: [(String, String)] = [
            ("Command-N", "Add note"),
            ("Command-Return", "Save note"),
            ("Command-Shift-N", "New project"),
            ("Command-E", "Export project"),
            ("Command-Shift-E", "Export open notes"),
            ("Command-I", "Import project"),
            ("Command-[", "Earlier round"),
            ("Command-]", "Later round"),
            ("Command-1", "Projects"),
            ("Command-2", "Review"),
            ("Up / Down", "Move through notes"),
            ("Option-Up", "First note"),
            ("Option-Down", "Last note"),
            ("F", "Mark fixed, when not typing"),
            ("O", "Still open, when not typing"),
            ("Command-Z", "Undo review action"),
            ("Escape", "Close form or leave a past round"),
            ("Command-/", "This sheet")
        ]

        var y: CGFloat = 68
        for (key, action) in rows {
            let keyLabel = makeLabel(key, font: Theme.roundFont(), color: Theme.primary)
            keyLabel.frame = NSRect(x: 28, y: y, width: 160, height: 18)
            let actionLabel = makeLabel(action, font: Theme.bodyFont(), color: Theme.secondary)
            actionLabel.frame = NSRect(x: 196, y: y, width: 236, height: 18)
            root.addSubview(keyLabel)
            root.addSubview(actionLabel)
            y += 24
        }

        let close = MargiloButton(title: "Close", target: self, action: #selector(closeSheet))
        close.kind = .secondary
        close.frame = NSRect(x: 352, y: 516, width: 80, height: 28)
        root.addSubview(close)
    }

    @objc private func closeSheet() {
        view.window?.sheetParent?.endSheet(view.window!)
    }
}
