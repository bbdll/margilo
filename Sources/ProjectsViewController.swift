import AppKit

protocol ProjectsViewControllerDelegate: AnyObject {
    func projectsViewDidRequestNewProject(_ controller: ProjectsViewController)
    func projectsView(_ controller: ProjectsViewController, didOpen projectID: UUID)
    func projectsView(_ controller: ProjectsViewController, didRequestRename projectID: UUID)
    func projectsView(_ controller: ProjectsViewController, didRequestDelete projectID: UUID)
    func projectsView(_ controller: ProjectsViewController, didRequestExport projectID: UUID)
}

final class ProjectsViewController: NSViewController {
    weak var delegate: ProjectsViewControllerDelegate?
    var session: Session!

    private let root = GrainView()
    private let titleLabel = makeLabel("Projects", font: Theme.projectNameFont(), color: Theme.primary)
    private let subtitleLabel = makeLabel("Review rounds for each piece of work.", font: Theme.bodyFont(), color: Theme.secondary)
    private let newButton = MargiloButton(title: "New project", target: nil, action: nil)
    private let headerRule = HairlineView()
    private let columnName = makeSectionLabel("Project")
    private let columnRound = makeSectionLabel("Round")
    private let columnStates = makeSectionLabel("States")
    private let columnOpen = makeSectionLabel("Open")
    private let scroll = NSScrollView()
    private let list = ProjectListView()
    private let emptyLabel = makeLabel("No projects yet. Create one to start a round.", font: Theme.noteFont(), color: Theme.secondary)
    private let footerRule = HairlineView()
    private let footerLabel = makeLabel("", font: Theme.roundFont(), color: Theme.secondary)

    override func loadView() {
        root.fill = Theme.canvas
        root.grainAlpha = 0.4
        view = root
        root.autoresizingMask = [.width, .height]

        newButton.kind = .primary
        newButton.target = self
        newButton.action = #selector(newProject)
        newButton.keyEquivalent = ""

        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.documentView = list
        list.owner = self

        emptyLabel.alignment = .center
        emptyLabel.isHidden = true

        [titleLabel, subtitleLabel, newButton, headerRule, columnName, columnRound, columnStates, columnOpen, scroll, emptyLabel, footerRule, footerLabel].forEach {
            root.addSubview($0)
        }
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        let bounds = view.bounds
        let left: CGFloat = 48
        let right: CGFloat = bounds.width - 48
        let chrome: CGFloat = 36
        titleLabel.frame = NSRect(x: left, y: chrome + 20, width: 280, height: 28)
        subtitleLabel.frame = NSRect(x: left, y: chrome + 52, width: 420, height: 18)
        newButton.frame = NSRect(x: right - 124, y: chrome + 22, width: 124, height: 30)
        headerRule.frame = NSRect(x: 0, y: chrome + 88, width: bounds.width, height: Theme.hairlineWidth(for: view))

        let roundX = bounds.width * 0.46
        let clusterWidth = ProjectListView.markColumn * 3
        let statesLeft = right - 88 - clusterWidth
        columnName.frame = NSRect(x: left, y: chrome + 104, width: 200, height: 16)
        columnRound.frame = NSRect(x: roundX, y: chrome + 104, width: 160, height: 16)
        columnStates.alignment = .left
        let statesInset = columnStates.alignmentRectInsets.left
        columnStates.frame = NSRect(x: statesLeft - statesInset, y: chrome + 104, width: clusterWidth + statesInset, height: 16)
        columnOpen.alignment = .right
        columnOpen.frame = NSRect(x: right - 80, y: chrome + 104, width: 80, height: 16)

        scroll.frame = NSRect(x: 0, y: chrome + 132, width: bounds.width, height: bounds.height - chrome - 188)
        list.frame = NSRect(x: 0, y: 0, width: bounds.width, height: max(scroll.bounds.height, CGFloat(session.projects.count) * ProjectListView.rowHeight + 16))
        emptyLabel.frame = NSRect(x: 48, y: bounds.midY - 10, width: bounds.width - 96, height: 22)
        footerRule.frame = NSRect(x: left, y: bounds.height - 52, width: right - left, height: Theme.hairlineWidth(for: view))
        let footerInset = footerLabel.alignmentRectInsets.left
        footerLabel.frame = NSRect(x: left - footerInset, y: bounds.height - 36, width: right - left + footerInset, height: 16)
        list.needsDisplay = true
    }

    func reload() {
        emptyLabel.isHidden = !session.projects.isEmpty
        scroll.isHidden = session.projects.isEmpty
        let open = session.projects.reduce(0) { $0 + $1.openCount }
        let projectWord = session.projects.count == 1 ? "project" : "projects"
        footerLabel.stringValue = session.projects.isEmpty
            ? ""
            : "\(session.projects.count) \(projectWord)   \(String(format: "%02d", open)) open notes   Select a project to review the current round"
        footerLabel.isHidden = session.projects.isEmpty
        footerRule.isHidden = session.projects.isEmpty
        view.needsLayout = true
        list.needsDisplay = true
    }

    @objc private func newProject() {
        delegate?.projectsViewDidRequestNewProject(self)
    }

    fileprivate func open(_ id: UUID) {
        delegate?.projectsView(self, didOpen: id)
    }

    fileprivate func rename(_ id: UUID) {
        delegate?.projectsView(self, didRequestRename: id)
    }

    fileprivate func delete(_ id: UUID) {
        delegate?.projectsView(self, didRequestDelete: id)
    }

    fileprivate func export(_ id: UUID) {
        delegate?.projectsView(self, didRequestExport: id)
    }
}

private final class ProjectListView: FlippedView {
    static let rowHeight: CGFloat = 148
    static let markSize: CGFloat = 12
    static let markColumn: CGFloat = 56
    weak var owner: ProjectsViewController?
    private var hoverIndex: Int?

    override func draw(_ dirtyRect: NSRect) {
        guard let owner else { return }
        let projects = owner.session.projects
        let left: CGFloat = 48
        let right: CGFloat = bounds.width - 48
        let roundX = bounds.width * 0.46
        let statesRight = right - 88
        let rowHeight = Self.rowHeight

        for (index, project) in projects.enumerated() {
            let row = NSRect(x: 24, y: CGFloat(index) * rowHeight, width: bounds.width - 48, height: rowHeight)
            if hoverIndex == index {
                Theme.selection.setFill()
                row.fill()
            }
            Theme.hairline.setFill()
            NSRect(x: left, y: row.maxY - Theme.hairlineWidth(for: self), width: right - left, height: Theme.hairlineWidth(for: self)).fill()

            let name = NSAttributedString(
                string: project.name,
                attributes: [
                    .font: Theme.projectNameFont(),
                    .foregroundColor: Theme.primary
                ]
            )
            name.draw(at: NSPoint(x: left, y: row.minY + 22))

            let round = project.currentRound
            let preview: String
            if let note = ReviewLogic.notesToCarry(from: round).first {
                let location = note.trimmedLocation.isEmpty ? "No location" : note.trimmedLocation
                preview = "\(location)  \(ReviewLogic.firstLine(of: note.text))"
            } else {
                preview = "No open notes"
            }
            (preview as NSString).draw(
                with: NSRect(x: left, y: row.minY + 62, width: roundX - left - 32, height: 22),
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                attributes: [
                    .font: Theme.bodyFont(),
                    .foregroundColor: Theme.secondary
                ]
            )

            let updated = NSAttributedString(
                string: Theme.dateString(project.lastUpdated),
                attributes: [
                    .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .regular),
                    .foregroundColor: Theme.secondary
                ]
            )
            updated.draw(at: NSPoint(x: left, y: row.minY + 96))

            let roundLabel = NSAttributedString(
                string: round.label,
                attributes: [
                    .font: Theme.roundFont(),
                    .foregroundColor: Theme.secondary
                ]
            )
            roundLabel.draw(at: NSPoint(x: roundX, y: row.minY + 44))

            let counts: [(NoteState, Int)] = [
                (.unchecked, round.uncheckedCount),
                (.open, round.openOnlyCount),
                (.fixed, round.fixedCount)
            ]
            let clusterWidth = Self.markColumn * 3
            var markX = statesRight - clusterWidth
            let markY = row.minY + 42
            for (state, count) in counts {
                drawCountMark(state, count: count, x: markX, y: markY)
                markX += Self.markColumn
            }

            let count = String(format: "%02d", project.openCount)
            let countText = NSAttributedString(
                string: count,
                attributes: [
                    .font: Theme.roundFontMedium(),
                    .foregroundColor: Theme.primary
                ]
            )
            let countSize = countText.size()
            countText.draw(at: NSPoint(x: right - countSize.width, y: row.minY + 44))
        }
    }

    private func drawCountMark(_ state: NoteState, count: Int, x: CGFloat, y: CGFloat) {
        StateMark.draw(state, in: NSRect(x: x, y: y, width: Self.markSize, height: Self.markSize), color: Theme.secondary)
        let text = NSAttributedString(
            string: String(format: "%02d", count),
            attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
                .foregroundColor: Theme.secondary
            ]
        )
        text.draw(at: NSPoint(x: x + Self.markSize + 6, y: y - 2))
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self, userInfo: nil))
    }

    override func mouseMoved(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let index = Int(point.y / Self.rowHeight)
        let next = owner?.session.projects.indices.contains(index) == true ? index : nil
        if next != hoverIndex {
            hoverIndex = next
            needsDisplay = true
        }
    }

    override func mouseExited(with event: NSEvent) {
        hoverIndex = nil
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        guard let owner else { return }
        let point = convert(event.locationInWindow, from: nil)
        let index = Int(point.y / Self.rowHeight)
        guard owner.session.projects.indices.contains(index) else { return }
        let id = owner.session.projects[index].id
        if event.clickCount == 2 {
            owner.rename(id)
        } else {
            owner.open(id)
        }
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        guard let owner else { return nil }
        let point = convert(event.locationInWindow, from: nil)
        let index = Int(point.y / Self.rowHeight)
        guard owner.session.projects.indices.contains(index) else { return nil }
        let id = owner.session.projects[index].id
        let menu = NSMenu()
        menu.addItem(withTitle: "Open", action: #selector(openFromMenu(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Rename", action: #selector(renameFromMenu(_:)), keyEquivalent: "")
        menu.addItem(withTitle: "Export", action: #selector(exportFromMenu(_:)), keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Delete", action: #selector(deleteFromMenu(_:)), keyEquivalent: "")
        menu.items.forEach { $0.representedObject = id; $0.target = self }
        return menu
    }

    @objc private func openFromMenu(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { owner?.open(id) }
    }

    @objc private func renameFromMenu(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { owner?.rename(id) }
    }

    @objc private func exportFromMenu(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { owner?.export(id) }
    }

    @objc private func deleteFromMenu(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { owner?.delete(id) }
    }
}
