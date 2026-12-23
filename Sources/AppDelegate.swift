import AppKit
import UniformTypeIdentifiers

final class MargiloWindow: NSWindow {
    var allowDemoFrame = false

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        if allowDemoFrame { return frameRect }
        return super.constrainFrameRect(frameRect, to: screen)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, ProjectsViewControllerDelegate, ReviewViewControllerDelegate, NSWindowDelegate, NSMenuItemValidation {
    private let options: LaunchOptions
    private var session: Session!
    private var window: MargiloWindow!
    private var projectsController: ProjectsViewController!
    private var reviewController: ReviewViewController!
    private var showingReview = false

    init(options: LaunchOptions) {
        self.options = options
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: .darkAqua)

        let directory = options.dataDirectory ?? Store.defaultDirectory()
        let store = Store(directory: directory)
        session = Session(store: store)
        do {
            try session.load(seedSamplesIfEmpty: true)
        } catch {
            showError("Could not load projects: \(error.localizedDescription)")
        }

        projectsController = ProjectsViewController()
        projectsController.session = session
        projectsController.delegate = self

        reviewController = ReviewViewController()
        reviewController.session = session
        reviewController.delegate = self

        let content = NSView(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))
        content.wantsLayer = true
        content.layer?.backgroundColor = Theme.canvas.cgColor

        window = MargiloWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1440, height: 900),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Margilo"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = Theme.canvas
        window.isOpaque = true
        window.minSize = NSSize(width: 1000, height: 680)
        window.delegate = self
        window.contentView = content
        window.center()

        projectsController.view.frame = content.bounds
        projectsController.view.autoresizingMask = [.width, .height]
        reviewController.view.frame = content.bounds
        reviewController.view.autoresizingMask = [.width, .height]
        content.addSubview(projectsController.view)
        content.addSubview(reviewController.view)

        buildMenu()

        if options.demo == "review" {
            reviewController.showsFixedGroupForDemo = true
            if let first = session.projects.first(where: { $0.name == "Festival map" }) ?? session.projects.first {
                session.openProject(first.id)
            }
            showReview()
        } else if options.demo == "projects" {
            session.closeProject()
            showProjects()
        } else if let first = session.projects.first {
            session.openProject(first.id)
            showReview()
        } else {
            showProjects()
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        if options.demo != nil || options.screenshotPath != nil {
            window.allowDemoFrame = true
            let screen = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1512, height: 982)
            let width: CGFloat = 1440
            let height: CGFloat = 900
            let x = screen.minX + max(0, (screen.width - width) / 2)
            let y = screen.minY + max(0, (screen.height - height) / 2)
            window.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
            window.contentView?.frame = window.contentView?.bounds ?? .zero
        }

        if let path = options.windowIDFile {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                let id = self.window.windowNumber
                try? "\(id)".write(toFile: path, atomically: true, encoding: .utf8)
            }
        }

        if options.demo != nil || options.screenshotPath != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                self.forceDemoFrame()
            }
        }

        if let path = options.screenshotPath {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.forceDemoFrame()
                self.writeScreenshot(to: path)
            }
        }
    }

    private func forceDemoFrame() {
        let screen = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1512, height: 982)
        let width: CGFloat = 1440
        let height: CGFloat = 900
        let x = screen.minX + max(0, (screen.width - width) / 2)
        let y = screen.minY + max(0, (screen.height - height) / 2)
        window.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        projectsController.view.frame = window.contentView?.bounds ?? projectsController.view.frame
        reviewController.view.frame = window.contentView?.bounds ?? reviewController.view.frame
        projectsController.view.needsLayout = true
        reviewController.view.needsLayout = true
        window.layoutIfNeeded()
    }

    private func writeScreenshot(to path: String) {
        window.layoutIfNeeded()
        window.displayIfNeeded()
        let view = window.contentView?.superview ?? window.contentView
        guard let view else { return }
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        try? data.write(to: URL(fileURLWithPath: path))
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func windowDidResize(_ notification: Notification) {
        projectsController.view.needsLayout = true
        reviewController.view.needsLayout = true
    }

    func projectsViewDidRequestNewProject(_ controller: ProjectsViewController) {
        createProject()
    }

    func projectsView(_ controller: ProjectsViewController, didOpen projectID: UUID) {
        session.openProject(projectID)
        showReview()
    }

    func projectsView(_ controller: ProjectsViewController, didRequestRename projectID: UUID) {
        session.openProject(projectID)
        renameProject()
        showProjects()
    }

    func projectsView(_ controller: ProjectsViewController, didRequestDelete projectID: UUID) {
        session.openProject(projectID)
        deleteProject()
        showProjects()
    }

    func projectsView(_ controller: ProjectsViewController, didRequestExport projectID: UUID) {
        session.openProject(projectID)
        exportProject()
    }

    func reviewViewDidRequestProjects(_ controller: ReviewViewController) {
        showProjects()
    }

    func reviewViewDidRequestNewProject(_ controller: ReviewViewController) {
        createProject()
    }

    func reviewViewDidChange(_ controller: ReviewViewController) {
        projectsController.reload()
    }

    @objc func createProject() {
        let alert = NSAlert()
        alert.messageText = "New project"
        alert.informativeText = "Name the project and the first round."
        alert.addButton(withTitle: "Create")
        alert.addButton(withTitle: "Cancel")
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 62))
        let nameField = NSTextField(frame: NSRect(x: 0, y: 34, width: 280, height: 24))
        nameField.placeholderString = "Project name"
        let roundField = NSTextField(frame: NSRect(x: 0, y: 4, width: 280, height: 24))
        roundField.placeholderString = "First round"
        roundField.stringValue = "Proof 1"
        container.addSubview(nameField)
        container.addSubview(roundField)
        alert.accessoryView = container
        alert.window.initialFirstResponder = nameField
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try session.createProject(name: nameField.stringValue, firstRoundLabel: roundField.stringValue)
            showReview()
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func addNote() {
        if !showingReview {
            if session.currentProject == nil, let first = session.projects.first {
                session.openProject(first.id)
            }
            guard session.currentProject != nil else { return }
            showReview()
        }
        guard session.isViewingCurrentRound else { return }
        reviewController.beginAddNote()
    }

    @objc func saveNote() {
        guard showingReview, session.isViewingCurrentRound else { return }
        reviewController.saveNoteFromKeyboard()
    }

    @objc func showProjectsAction() {
        showProjects()
    }

    @objc func showReviewAction() {
        if session.currentProject == nil, let first = session.projects.first {
            session.openProject(first.id)
        }
        guard session.currentProject != nil else {
            showProjects()
            return
        }
        showReview()
    }

    @objc func startNextRound() {
        showReviewAction()
        guard session.isViewingCurrentRound else { return }
        reviewController.startNextRoundFromMenu()
    }

    @objc func renameProject() {
        guard let project = session.currentProject ?? session.projects.first else { return }
        if session.currentProjectID != project.id {
            session.openProject(project.id)
        }
        guard let name = promptText(
            title: "Rename project",
            message: "History stays with this project.",
            defaultValue: project.name,
            confirm: "Rename"
        ) else { return }
        do {
            try session.renameProject(name)
            refresh()
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func deleteProject() {
        guard let project = session.currentProject else { return }
        let ok = confirmAction(
            title: "Delete \(project.name)?",
            message: "This removes every round and note in the project.",
            confirm: "Delete",
            destructive: true
        )
        guard ok else { return }
        do {
            try session.deleteProject(project.id)
            showProjects()
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func exportProject() {
        if session.currentProject == nil, showingReview == false, let first = session.projects.first {
            session.openProject(first.id)
        }
        guard let project = session.currentProject else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(project.name).json"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try session.exportCurrent(to: url)
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func importProject() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try session.importProject(from: url)
            showReview()
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func resetSamples() {
        let ok = confirmAction(
            title: "Reset samples?",
            message: "Festival map, Winter menu and Spring catalogue return to their original rounds. Other projects stay.",
            confirm: "Reset samples"
        )
        guard ok else { return }
        do {
            try session.resetSamples()
            refresh()
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func showShortcuts() {
        let sheet = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 560),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        sheet.title = "Keyboard shortcuts"
        sheet.backgroundColor = Theme.pane
        sheet.appearance = NSAppearance(named: .darkAqua)
        let controller = ShortcutsSheet()
        sheet.contentViewController = controller
        window.beginSheet(sheet) { _ in }
    }

    @objc func earlierRound() {
        guard showingReview, session.currentProject != nil else { return }
        session.viewRound(max(session.viewingRoundIndex - 1, 0))
        reviewController.reload()
    }

    @objc func laterRound() {
        guard showingReview, let project = session.currentProject else { return }
        session.viewRound(min(session.viewingRoundIndex + 1, project.currentIndex))
        reviewController.reload()
    }

    @objc func selectPreviousNote() {
        guard showingReview else { return }
        reviewController.moveSelection(-1)
    }

    @objc func selectNextNote() {
        guard showingReview else { return }
        reviewController.moveSelection(1)
    }

    @objc func selectFirstNote() {
        guard showingReview else { return }
        reviewController.moveToEdge(first: true)
    }

    @objc func selectLastNote() {
        guard showingReview else { return }
        reviewController.moveToEdge(first: false)
    }

    @objc func markFixedAction() {
        guard showingReview, session.isViewingCurrentRound else { return }
        reviewController.markFixedFromMenu()
    }

    @objc func markStillOpenAction() {
        guard showingReview, session.isViewingCurrentRound else { return }
        reviewController.markStillOpenFromMenu()
    }

    @objc func undoReview() {
        if viewIsEditingText() {
            NSApp.sendAction(Selector(("undo:")), to: nil, from: self)
            return
        }
        session.undoLastReview()
        refresh()
    }

    @objc func exportOpenNotes() {
        if session.currentProject == nil, let first = session.projects.first {
            session.openProject(first.id)
        }
        guard let project = session.currentProject, let round = session.viewingRound else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "\(project.name) \(round.label) open notes.txt"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = ReviewLogic.openNotesSummary(projectName: project.name, round: round)
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            showError(error.localizedDescription)
        }
    }

    @objc func cancelAction() {
        if reviewController.isAddingNote {
            reviewController.cancelAddNoteFromKeyboard()
            return
        }
        if showingReview, !session.isViewingCurrentRound {
            reviewController.returnFromPastRound()
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(addNote):
            if showingReview {
                return session.currentProject != nil && session.isViewingCurrentRound
            }
            return !session.projects.isEmpty
        case #selector(saveNote), #selector(startNextRound),
             #selector(markFixedAction), #selector(markStillOpenAction):
            return session.currentProject != nil && session.isViewingCurrentRound
        case #selector(selectPreviousNote), #selector(selectNextNote),
             #selector(selectFirstNote), #selector(selectLastNote),
             #selector(earlierRound), #selector(laterRound):
            return showingReview && session.currentProject != nil
        case #selector(undoReview):
            if viewIsEditingText() { return true }
            menuItem.title = session.undoManager.undoMenuItemTitle
            return session.undoManager.canUndo
        case #selector(exportOpenNotes), #selector(exportProject):
            return session.currentProject != nil || !session.projects.isEmpty
        default:
            return true
        }
    }

    private func viewIsEditingText() -> Bool {
        window.firstResponder is NSTextView
    }

    private func showProjects() {
        showingReview = false
        session.closeProject()
        reviewController.view.isHidden = true
        projectsController.view.isHidden = false
        projectsController.reload()
        window.makeFirstResponder(projectsController.view)
    }

    private func showReview() {
        showingReview = true
        projectsController.view.isHidden = true
        reviewController.view.isHidden = false
        reviewController.reload()
        reviewController.focusNoteList()
    }

    private func refresh() {
        projectsController.reload()
        reviewController.reload()
    }

    private func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Margilo", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit Margilo", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "New Project", action: #selector(createProject), keyEquivalent: "n")
        fileMenu.items.last?.keyEquivalentModifierMask = [.command, .shift]
        fileMenu.addItem(withTitle: "Import Project…", action: #selector(importProject), keyEquivalent: "i")
        fileMenu.addItem(withTitle: "Export Project…", action: #selector(exportProject), keyEquivalent: "e")
        fileMenu.addItem(withTitle: "Export Open Notes…", action: #selector(exportOpenNotes), keyEquivalent: "e")
        fileMenu.items.last?.keyEquivalentModifierMask = [.command, .shift]
        fileMenu.addItem(NSMenuItem.separator())
        fileMenu.addItem(withTitle: "Reset Samples", action: #selector(resetSamples), keyEquivalent: "")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: #selector(undoReview), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        main.addItem(editItem)

        let noteItem = NSMenuItem()
        let noteMenu = NSMenu(title: "Note")
        noteMenu.addItem(withTitle: "Add Note", action: #selector(addNote), keyEquivalent: "n")
        noteMenu.addItem(withTitle: "Save Note", action: #selector(saveNote), keyEquivalent: "\r")
        noteMenu.addItem(withTitle: "Mark Fixed", action: #selector(markFixedAction), keyEquivalent: "")
        noteMenu.addItem(withTitle: "Still Open", action: #selector(markStillOpenAction), keyEquivalent: "")
        noteMenu.addItem(withTitle: "Previous Note", action: #selector(selectPreviousNote), keyEquivalent: "")
        noteMenu.addItem(withTitle: "Next Note", action: #selector(selectNextNote), keyEquivalent: "")
        noteMenu.addItem(withTitle: "First Note", action: #selector(selectFirstNote), keyEquivalent: "")
        noteMenu.addItem(withTitle: "Last Note", action: #selector(selectLastNote), keyEquivalent: "")
        noteMenu.addItem(withTitle: "Cancel", action: #selector(cancelAction), keyEquivalent: "\u{1b}")
        noteItem.submenu = noteMenu
        main.addItem(noteItem)

        let projectItem = NSMenuItem()
        let projectMenu = NSMenu(title: "Project")
        projectMenu.addItem(withTitle: "Start Next Round", action: #selector(startNextRound), keyEquivalent: "")
        projectMenu.addItem(withTitle: "Rename Project", action: #selector(renameProject), keyEquivalent: "")
        projectMenu.addItem(withTitle: "Delete Project…", action: #selector(deleteProject), keyEquivalent: "")
        projectMenu.addItem(NSMenuItem.separator())
        projectMenu.addItem(withTitle: "Earlier Round", action: #selector(earlierRound), keyEquivalent: "[")
        projectMenu.addItem(withTitle: "Later Round", action: #selector(laterRound), keyEquivalent: "]")
        projectItem.submenu = projectMenu
        main.addItem(projectItem)

        let viewItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")
        viewMenu.addItem(withTitle: "Projects", action: #selector(showProjectsAction), keyEquivalent: "1")
        viewMenu.addItem(withTitle: "Review", action: #selector(showReviewAction), keyEquivalent: "2")
        viewItem.submenu = viewMenu
        main.addItem(viewItem)

        let helpItem = NSMenuItem()
        let helpMenu = NSMenu(title: "Help")
        helpMenu.addItem(withTitle: "Keyboard Shortcuts", action: #selector(showShortcuts), keyEquivalent: "/")
        helpItem.submenu = helpMenu
        main.addItem(helpItem)

        for item in main.items {
            item.submenu?.items.forEach { menuItem in
                if menuItem.action == #selector(createProject)
                    || menuItem.action == #selector(importProject)
                    || menuItem.action == #selector(exportProject)
                    || menuItem.action == #selector(resetSamples)
                    || menuItem.action == #selector(addNote)
                    || menuItem.action == #selector(saveNote)
                    || menuItem.action == #selector(selectPreviousNote)
                    || menuItem.action == #selector(selectNextNote)
                    || menuItem.action == #selector(selectFirstNote)
                    || menuItem.action == #selector(selectLastNote)
                    || menuItem.action == #selector(markFixedAction)
                    || menuItem.action == #selector(markStillOpenAction)
                    || menuItem.action == #selector(undoReview)
                    || menuItem.action == #selector(exportOpenNotes)
                    || menuItem.action == #selector(startNextRound)
                    || menuItem.action == #selector(renameProject)
                    || menuItem.action == #selector(deleteProject)
                    || menuItem.action == #selector(earlierRound)
                    || menuItem.action == #selector(laterRound)
                    || menuItem.action == #selector(showProjectsAction)
                    || menuItem.action == #selector(showReviewAction)
                    || menuItem.action == #selector(showShortcuts)
                    || menuItem.action == #selector(cancelAction) {
                    menuItem.target = self
                }
            }
        }

        NSApp.mainMenu = main
    }
}
