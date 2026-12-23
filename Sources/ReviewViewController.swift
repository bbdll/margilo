import AppKit

protocol ReviewViewControllerDelegate: AnyObject {
    func reviewViewDidRequestProjects(_ controller: ReviewViewController)
    func reviewViewDidRequestNewProject(_ controller: ReviewViewController)
    func reviewViewDidChange(_ controller: ReviewViewController)
}

final class ReviewRootView: GrainView {
    weak var controller: ReviewViewController?

    override func keyDown(with event: NSEvent) {
        if controller?.handleKey(event) != true {
            super.keyDown(with: event)
        }
    }
}

final class ReviewViewController: NSViewController, RoundSelectorViewDelegate, NSTextFieldDelegate, NSTextViewDelegate {
    weak var delegate: ReviewViewControllerDelegate?
    var session: Session!

    private let root = ReviewRootView()
    private let sidebar = GrainView()
    private let sidebarRule = HairlineView()
    private let switcherTitle = makeSectionLabel("Projects")
    private let switcher = ProjectSwitcherView()
    private let projectsButton = MargiloButton(title: "All projects", target: nil, action: nil)

    private let topBar = GrainView()
    private let projectTitle = makeLabel("", font: Theme.projectNameFont(), color: Theme.primary)
    private let roundSelector = RoundSelectorView()
    private let nextRoundButton = MargiloButton(title: "Start next round", target: nil, action: nil)
    private let renameRoundButton = MargiloButton(title: "Rename round", target: nil, action: nil)

    private let listPane = GrainView()
    private let listRule = HairlineView()
    private let listScroll = NSScrollView()
    private let noteList = NoteListView()
    private let emptyNotes = makeLabel("No notes in this round. Press Command-N to add one.", font: Theme.noteFont(), color: Theme.secondary)
    private let listFooter = makeLabel("", font: Theme.roundFont(), color: Theme.secondary)

    private let inspector = GrainView()
    private let inspectorRule = HairlineView()
    private let readOnlyLabel = makeLabel("", font: Theme.titleFont(), color: Theme.primary)
    private let returnButton = MargiloButton(title: "Return to current round", target: nil, action: nil)
    private let stateMark = StateMarkView()
    private let stateLabel = makeLabel("", font: Theme.titleFont(), color: Theme.primary)
    private let originLabel = makeLabel("", font: Theme.roundFont(), color: Theme.secondary)
    private let locationCaption = makeSectionLabel("Location")
    private let locationValue = makeLabel("", font: Theme.roundFont(), color: Theme.secondary)
    private let noteCaption = makeSectionLabel("Correction")
    private let noteBody = makeLabel("", font: Theme.noteFont(), color: Theme.primary)
    private let recordedFixCaption = makeSectionLabel("What changed")
    private let recordedFix = makeLabel("", font: Theme.bodyFont(), color: Theme.secondary)
    private let historyCaption = makeSectionLabel("History")
    private let historyScroll = NSScrollView()
    private let historyView = HistoryListView()
    private let editCaption = makeSectionLabel("Updated correction")
    private let editField = MargiloField()
    private let stillOpenButton = MargiloButton(title: "Still open", target: nil, action: nil)
    private let fixedButton = MargiloButton(title: "Fixed", target: nil, action: nil)
    private let addButton = MargiloButton(title: "Add note", target: nil, action: nil)

    private let formLocationCaption = makeSectionLabel("Location")
    private let formLocation = MargiloField()
    private let formTextCaption = makeSectionLabel("Correction")
    private let formScroll = NSScrollView()
    private let formText = NSTextView()
    private let saveNoteButton = MargiloButton(title: "Save note", target: nil, action: nil)
    private let cancelNoteButton = MargiloButton(title: "Cancel", target: nil, action: nil)

    private let saveBanner = GrainView()
    private let saveBannerLabel = makeLabel("Could not save. The draft is still here.", font: Theme.bodyFont(), color: Theme.primary)
    private let retryButton = MargiloButton(title: "Retry", target: nil, action: nil)

    private var addingNote = false
    private var movingNoteID: UUID?
    private var movingFromY: CGFloat?

    private let fixedCollapsedKey = "Margilo.fixedGroupCollapsed"
    var showsFixedGroupForDemo = false

    var fixedGroupCollapsed: Bool {
        get {
            if showsFixedGroupForDemo { return false }
            if UserDefaults.standard.object(forKey: fixedCollapsedKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: fixedCollapsedKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: fixedCollapsedKey) }
    }

    override func loadView() {
        root.fill = Theme.canvas
        root.grainAlpha = 0.4
        root.acceptsKeys = true
        root.controller = self
        view = root

        sidebar.fill = Theme.pane
        sidebar.grainAlpha = 0.18
        topBar.fill = Theme.pane
        topBar.grainAlpha = 0.12
        listPane.fill = Theme.canvas
        listPane.grainAlpha = 0.22
        inspector.fill = Theme.pane
        inspector.grainAlpha = 0.18
        saveBanner.fill = Theme.selection
        saveBanner.isHidden = true

        projectsButton.kind = .quiet
        projectsButton.target = self
        projectsButton.action = #selector(showProjects)
        nextRoundButton.kind = .secondary
        nextRoundButton.target = self
        nextRoundButton.action = #selector(startNextRound)
        renameRoundButton.kind = .quiet
        renameRoundButton.target = self
        renameRoundButton.action = #selector(renameRound)
        returnButton.kind = .secondary
        returnButton.target = self
        returnButton.action = #selector(returnToCurrent)
        stillOpenButton.kind = .secondary
        stillOpenButton.target = self
        stillOpenButton.action = #selector(markStillOpen)
        stillOpenButton.title = "Still open  O"
        stillOpenButton.toolTip = "Still open (O)"
        fixedButton.kind = .primary
        fixedButton.target = self
        fixedButton.action = #selector(markFixed)
        fixedButton.title = "Fixed  F"
        fixedButton.toolTip = "Fixed (F)"
        addButton.kind = .secondary
        addButton.target = self
        addButton.action = #selector(addNoteClicked)
        saveNoteButton.kind = .primary
        saveNoteButton.target = self
        saveNoteButton.action = #selector(saveNote)
        saveNoteButton.keyEquivalent = "\r"
        saveNoteButton.keyEquivalentModifierMask = [.command]
        cancelNoteButton.kind = .quiet
        cancelNoteButton.target = self
        cancelNoteButton.action = #selector(cancelAddNote)
        retryButton.kind = .primary
        retryButton.target = self
        retryButton.action = #selector(retrySave)

        roundSelector.delegate = self
        switcher.owner = self
        noteList.owner = self

        noteBody.maximumNumberOfLines = 0
        noteBody.lineBreakMode = .byWordWrapping
        noteBody.cell?.wraps = true
        noteBody.cell?.isScrollable = false
        recordedFix.maximumNumberOfLines = 0
        recordedFix.lineBreakMode = .byWordWrapping
        recordedFix.cell?.wraps = true

        historyScroll.drawsBackground = false
        historyScroll.hasVerticalScroller = true
        historyScroll.autohidesScrollers = true
        historyScroll.borderType = .noBorder
        historyScroll.documentView = historyView

        listScroll.drawsBackground = false
        listScroll.hasVerticalScroller = true
        listScroll.autohidesScrollers = true
        listScroll.borderType = .noBorder
        listScroll.documentView = noteList

        formLocation.placeholderString = "Optional, such as Panel C"
        formLocation.delegate = self
        editField.placeholderString = "Correction"
        editField.delegate = self
        editField.cell?.wraps = true
        editField.cell?.isScrollable = false
        editField.maximumNumberOfLines = 3

        formText.font = Theme.noteFont()
        formText.textColor = Theme.primary
        formText.backgroundColor = Theme.selection
        formText.insertionPointColor = Theme.primary
        formText.isRichText = false
        formText.delegate = self
        formText.textContainerInset = NSSize(width: 8, height: 8)
        formScroll.documentView = formText
        formScroll.hasVerticalScroller = true
        formScroll.borderType = .noBorder
        formScroll.drawsBackground = true
        formScroll.backgroundColor = Theme.selection

        emptyNotes.alignment = .center

        [
            sidebar, sidebarRule, topBar, roundSelector, listPane, listRule, inspector, inspectorRule, saveBanner
        ].forEach { root.addSubview($0) }

        [switcherTitle, switcher, projectsButton].forEach { sidebar.addSubview($0) }
        [projectTitle, nextRoundButton, renameRoundButton].forEach { topBar.addSubview($0) }
        [listScroll, emptyNotes, listFooter].forEach { listPane.addSubview($0) }
        [
            readOnlyLabel, returnButton, stateMark, stateLabel, originLabel,
            locationCaption, locationValue, noteCaption, noteBody,
            recordedFixCaption, recordedFix, historyCaption, historyScroll,
            editCaption, editField, stillOpenButton, fixedButton, addButton,
            formLocationCaption, formLocation, formTextCaption, formScroll, saveNoteButton, cancelNoteButton
        ].forEach { inspector.addSubview($0) }
        saveBanner.addSubview(saveBannerLabel)
        saveBanner.addSubview(retryButton)
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        layoutChrome()
        reloadVisible()
    }

    func reload() {
        reloadVisible()
        view.needsLayout = true
    }

    func focusNoteList() {
        view.window?.makeFirstResponder(noteList)
    }

    var isAddingNote: Bool { addingNote }

    func beginAddNote() {
        guard session.isViewingCurrentRound else { return }
        addingNote = true
        formLocation.stringValue = ""
        formText.string = ""
        reloadVisible()
        view.window?.makeFirstResponder(formText)
    }

    func saveNoteFromKeyboard() {
        guard session.isViewingCurrentRound, addingNote else { return }
        saveNote()
    }

    func cancelAddNoteFromKeyboard() {
        if addingNote {
            cancelAddNote()
        }
    }

    func returnFromPastRound() {
        guard !session.isViewingCurrentRound else { return }
        returnToCurrent()
    }

    @discardableResult
    func handleKey(_ event: NSEvent) -> Bool {
        let responder = view.window?.firstResponder
        if responder is NSTextView { return false }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
        switch event.keyCode {
        case 126:
            if flags.contains(.option) { moveToEdge(first: true) } else { moveSelection(-1) }
            return true
        case 125:
            if flags.contains(.option) { moveToEdge(first: false) } else { moveSelection(1) }
            return true
        case 53:
            if addingNote {
                cancelAddNote()
                return true
            }
            if !session.isViewingCurrentRound {
                returnToCurrent()
                return true
            }
            return false
        default:
            break
        }
        guard session.isViewingCurrentRound, flags.subtracting(.numericPad).isEmpty || flags == .capsLock else { return false }
        if chars == "f" {
            markFixed()
            return true
        }
        if chars == "o" {
            markStillOpen()
            return true
        }
        return false
    }

    func moveSelection(_ delta: Int) {
        guard let ordered = orderedNotes(), !ordered.isEmpty else { return }
        let current = ordered.firstIndex(where: { $0.id == session.selectedNoteID }) ?? 0
        let next = min(max(current + delta, 0), ordered.count - 1)
        selectNote(ordered[next].id)
    }

    func moveToEdge(first: Bool) {
        guard let ordered = orderedNotes(), let note = first ? ordered.first : ordered.last else { return }
        selectNote(note.id)
    }

    func roundSelector(_ selector: RoundSelectorView, didSelect index: Int) {
        session.viewRound(index)
        addingNote = false
        reload()
        delegate?.reviewViewDidChange(self)
    }

    fileprivate func openProject(_ id: UUID) {
        session.openProject(id)
        addingNote = false
        reload()
        delegate?.reviewViewDidChange(self)
    }

    fileprivate func selectNote(_ id: UUID) {
        session.selectNote(id)
        addingNote = false
        reloadVisible()
        focusNoteList()
    }

    fileprivate func toggleFixedGroup() {
        fixedGroupCollapsed.toggle()
        noteList.needsDisplay = true
        reloadVisible()
    }

    private func orderedNotes() -> [NoteSnapshot]? {
        guard let round = session.viewingRound else { return nil }
        let groups = ReviewLogic.grouped(round.notes)
        return groups.unchecked + groups.open + groups.fixed
    }

    private func layoutChrome() {
        let bounds = view.bounds
        let chrome: CGFloat = 36
        let sidebarWidth: CGFloat = bounds.width < 1180 ? 220 : 248
        let inspectorWidth: CGFloat = bounds.width < 1180 ? 340 : 400
        let topHeight: CGFloat = chrome + 128
        let bannerHeight: CGFloat = session.lastSaveError == nil ? 0 : 40

        sidebar.frame = NSRect(x: 0, y: 0, width: sidebarWidth, height: bounds.height)
        sidebarRule.vertical = true
        sidebarRule.frame = NSRect(x: sidebarWidth, y: 0, width: Theme.hairlineWidth(for: view), height: bounds.height)
        topBar.frame = NSRect(x: sidebarWidth, y: chrome, width: bounds.width - sidebarWidth, height: 52)
        roundSelector.frame = NSRect(x: sidebarWidth, y: chrome + 52, width: bounds.width - sidebarWidth, height: 76)
        inspector.frame = NSRect(x: bounds.width - inspectorWidth, y: topHeight, width: inspectorWidth, height: bounds.height - topHeight - bannerHeight)
        inspectorRule.vertical = true
        inspectorRule.frame = NSRect(x: bounds.width - inspectorWidth, y: topHeight, width: Theme.hairlineWidth(for: view), height: bounds.height - topHeight)
        listPane.frame = NSRect(
            x: sidebarWidth,
            y: topHeight,
            width: bounds.width - sidebarWidth - inspectorWidth,
            height: bounds.height - topHeight - bannerHeight
        )
        listRule.frame = .zero
        saveBanner.frame = NSRect(x: 0, y: bounds.height - 40, width: bounds.width, height: 40)
        saveBannerLabel.frame = NSRect(x: 20, y: 11, width: bounds.width - 140, height: 18)
        retryButton.frame = NSRect(x: bounds.width - 92, y: 6, width: 72, height: 28)

        switcherTitle.frame = NSRect(x: 20, y: 44, width: sidebarWidth - 40, height: 16)
        projectsButton.frame = NSRect(x: 12, y: bounds.height - 44, width: sidebarWidth - 24, height: 28)
        switcher.frame = NSRect(x: 0, y: 68, width: sidebarWidth, height: bounds.height - 124)

        projectTitle.frame = NSRect(x: 24, y: 14, width: topBar.bounds.width - 280, height: 28)
        nextRoundButton.frame = NSRect(x: topBar.bounds.width - 156, y: 12, width: 136, height: 28)
        renameRoundButton.frame = NSRect(x: topBar.bounds.width - 268, y: 12, width: 104, height: 28)

        listScroll.frame = NSRect(x: 0, y: 8, width: listPane.bounds.width, height: listPane.bounds.height - 40)
        emptyNotes.frame = NSRect(x: 24, y: listPane.bounds.midY - 10, width: listPane.bounds.width - 48, height: 22)
        let footerInset = listFooter.alignmentRectInsets.left
        listFooter.frame = NSRect(
            x: 28 - footerInset,
            y: listPane.bounds.height - 26,
            width: listPane.bounds.width - 56 + footerInset,
            height: 16
        )

        layoutInspector()
    }

    private func layoutInspector() {
        guard session != nil else { return }
        let width = inspector.bounds.width
        let left: CGFloat = 24
        let contentWidth = max(1, width - 48)
        var y: CGFloat = 20

        let readOnly = !session.isViewingCurrentRound
        readOnlyLabel.isHidden = !readOnly
        returnButton.isHidden = !readOnly
        if readOnly {
            readOnlyLabel.frame = NSRect(x: left, y: y, width: contentWidth, height: 18)
            y += 26
            returnButton.frame = NSRect(x: left, y: y, width: 196, height: 28)
            y += 44
        }

        let showForm = addingNote && session.isViewingCurrentRound
        setFormHidden(!showForm)
        setDetailHidden(showForm)

        if showForm {
            formLocationCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
            y += 22
            formLocation.frame = NSRect(x: left, y: y, width: contentWidth, height: 32)
            y += 48
            formTextCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
            y += 22
            formScroll.frame = NSRect(x: left, y: y, width: contentWidth, height: 160)
            y += 176
            saveNoteButton.frame = NSRect(x: left, y: y, width: 112, height: 30)
            cancelNoteButton.frame = NSRect(x: left + 120, y: y, width: 84, height: 30)
            return
        }

        let hasNote = session.selectedNote != nil
        stateMark.isHidden = !hasNote
        stateLabel.isHidden = !hasNote
        originLabel.isHidden = originLabel.stringValue.isEmpty || !hasNote
        if hasNote {
            stateMark.frame = NSRect(x: left, y: y + 3, width: 12, height: 12)
            stateLabel.frame = NSRect(x: left + 18, y: y, width: 120, height: 18)
            originLabel.frame = NSRect(x: left + 140, y: y, width: contentWidth - 140, height: 18)
            y += 28
        }

        locationCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
        y += 20
        locationValue.frame = NSRect(x: left, y: y, width: contentWidth, height: 18)
        y += 28
        noteCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
        y += 20
        let noteHeight = measuredTextHeight(noteBody.stringValue, font: Theme.noteFont(), width: contentWidth)
        noteBody.frame = NSRect(x: left, y: y, width: contentWidth, height: noteHeight)
        y += noteHeight + 12

        let showRecordedFix = hasNote && !(session.selectedNote?.fixDescription ?? "").isEmpty
        recordedFixCaption.isHidden = !showRecordedFix
        recordedFix.isHidden = !showRecordedFix
        if showRecordedFix {
            recordedFixCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
            y += 18
            let fixHeight = measuredTextHeight(recordedFix.stringValue, font: Theme.bodyFont(), width: contentWidth)
            recordedFix.frame = NSRect(x: left, y: y, width: contentWidth, height: fixHeight)
            y += fixHeight + 12
        }

        historyCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
        y += 20
        let natural = historyView.contentHeight(width: contentWidth)
        let historyHeight = min(max(natural, hasNote ? 48 : 24), 240)
        historyScroll.frame = NSRect(x: left, y: y, width: contentWidth, height: historyHeight)
        historyView.frame = NSRect(x: 0, y: 0, width: contentWidth, height: max(historyHeight, natural))
        y += historyHeight + 16

        let editing = session.isViewingCurrentRound && session.selectedNote?.state != .fixed && hasNote
        let canAdd = session.isViewingCurrentRound
        editCaption.isHidden = !editing
        editField.isHidden = !editing
        stillOpenButton.isHidden = !editing
        fixedButton.isHidden = !editing
        addButton.isHidden = !canAdd

        if editing {
            editCaption.frame = NSRect(x: left, y: y, width: contentWidth, height: 16)
            y += 20
            editField.frame = NSRect(x: left, y: y, width: contentWidth, height: 56)
            y += 68
            stillOpenButton.frame = NSRect(x: left, y: y, width: 124, height: 30)
            fixedButton.frame = NSRect(x: left + 132, y: y, width: 88, height: 30)
            if canAdd {
                if contentWidth >= 340 {
                    addButton.frame = NSRect(x: left + 228, y: y, width: 108, height: 30)
                } else {
                    addButton.frame = NSRect(x: left, y: y + 38, width: 108, height: 30)
                }
            }
        } else if canAdd {
            addButton.frame = NSRect(x: left, y: y, width: 112, height: 30)
        }
    }

    private func measuredTextHeight(_ text: String, font: NSFont, width: CGFloat) -> CGFloat {
        let bounds = (text as NSString).boundingRect(
            with: NSSize(width: width, height: 400),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font]
        )
        return max(18, ceil(bounds.height) + 2)
    }

    private func reloadVisible() {
        guard session != nil else { return }
        saveBanner.isHidden = session.lastSaveError == nil
        switcher.needsDisplay = true
        noteList.fixedCollapsed = fixedGroupCollapsed

        if let project = session.currentProject {
            projectTitle.stringValue = project.name
            roundSelector.rounds = project.rounds
            roundSelector.selectedIndex = session.viewingRoundIndex
            roundSelector.currentIndex = project.currentIndex
            roundSelector.openCount = session.viewingRound?.openCount ?? project.openCount
            nextRoundButton.isHidden = !session.isViewingCurrentRound
            renameRoundButton.isHidden = !session.isViewingCurrentRound
        } else {
            projectTitle.stringValue = ""
            roundSelector.rounds = []
            roundSelector.openCount = 0
        }

        if let round = session.viewingRound, !session.isViewingCurrentRound {
            readOnlyLabel.stringValue = "Read only  ·  \(Theme.dateString(round.createdAt))"
        }

        let notes = session.viewingRound?.notes ?? []
        emptyNotes.isHidden = !notes.isEmpty
        listScroll.isHidden = notes.isEmpty
        let groups = ReviewLogic.grouped(notes)
        let open = groups.unchecked.count + groups.open.count
        listFooter.stringValue = notes.isEmpty
            ? ""
            : "\(String(format: "%02d", open)) open   \(String(format: "%02d", groups.unchecked.count)) unchecked   \(String(format: "%02d", groups.fixed.count)) fixed"
        listFooter.isHidden = notes.isEmpty
        noteList.frame = NSRect(x: 0, y: 0, width: listPane.bounds.width, height: max(listScroll.bounds.height, noteList.contentHeight(for: notes)))
        noteList.needsDisplay = true

        if let note = session.selectedNote, let project = session.currentProject {
            stateMark.state = note.state
            stateLabel.stringValue = note.state.title
            if let origin = ReviewLogic.carriedFromLabel(for: note.id, in: project, viewingRoundIndex: session.viewingRoundIndex) {
                originLabel.stringValue = "from \(origin)"
            } else {
                originLabel.stringValue = ""
            }
            locationValue.stringValue = note.trimmedLocation.isEmpty ? "No location" : note.trimmedLocation
            noteBody.stringValue = note.text
            noteBody.preferredMaxLayoutWidth = inspector.bounds.width - 48
            recordedFix.stringValue = note.fixDescription ?? ""
            if note.state != .fixed {
                editField.stringValue = note.text
            }
            historyView.entries = ReviewLogic.history(
                for: note.id,
                in: project,
                through: session.viewingRoundIndex
            )
        } else {
            originLabel.stringValue = ""
            stateLabel.stringValue = ""
            locationValue.stringValue = ""
            noteBody.stringValue = addingNote ? "" : "Select a note to read it."
            recordedFix.stringValue = ""
            historyView.entries = []
        }
        historyView.needsDisplay = true
        layoutInspector()
        animateMovedNoteIfNeeded()
    }

    private func animateMovedNoteIfNeeded() {
        guard let movingNoteID, let fromY = movingFromY else { return }
        self.movingNoteID = nil
        self.movingFromY = nil
        guard !Theme.reduceMotion else { return }
        guard let toY = noteList.rowY(for: movingNoteID) else { return }
        noteList.animateRow(id: movingNoteID, from: fromY, to: toY)
    }

    private func setFormHidden(_ hidden: Bool) {
        [formLocationCaption, formLocation, formTextCaption, formScroll, saveNoteButton, cancelNoteButton].forEach {
            $0.isHidden = hidden
        }
        cancelNoteButton.keyEquivalent = hidden ? "" : "\u{1b}"
    }

    private func setDetailHidden(_ hidden: Bool) {
        [
            stateMark, stateLabel, originLabel, locationCaption, locationValue, noteCaption, noteBody,
            recordedFixCaption, recordedFix, historyCaption, historyScroll,
            editCaption, editField, stillOpenButton, fixedButton
        ].forEach { $0.isHidden = hidden }
    }

    @objc private func showProjects() {
        delegate?.reviewViewDidRequestProjects(self)
    }

    @objc private func startNextRound() {
        guard session.isViewingCurrentRound, let project = session.currentProject else { return }
        let items = ReviewLogic.carryItems(from: project.currentRound)
        let suggested = ReviewLogic.defaultNextLabel(after: project.currentRound.label, roundCount: project.rounds.count)
        guard let label = promptCarryForward(fromLabel: project.currentRound.label, nextLabel: suggested, items: items) else { return }
        do {
            try session.startNextRound(label: label)
            addingNote = false
            reload()
            delegate?.reviewViewDidChange(self)
        } catch {
            handle(error)
        }
    }

    @objc private func renameRound() {
        guard session.isViewingCurrentRound, let project = session.currentProject else { return }
        let index = session.viewingRoundIndex
        let current = project.rounds[index].label
        guard let label = promptText(
            title: "Rename round",
            message: "This changes the label only. Notes stay in this round.",
            defaultValue: current,
            confirm: "Rename"
        ) else { return }
        do {
            try session.renameRound(index: index, label: label)
            reload()
            delegate?.reviewViewDidChange(self)
        } catch {
            handle(error)
        }
    }

    @objc private func returnToCurrent() {
        session.returnToCurrentRound()
        addingNote = false
        reload()
    }

    @objc private func markStillOpen() {
        guard session.isViewingCurrentRound, let id = session.selectedNoteID else { return }
        movingNoteID = id
        movingFromY = noteList.rowY(for: id)
        do {
            try session.markStillOpen(noteID: id, updatedText: editField.stringValue, location: session.selectedNote?.location ?? "")
            reload()
            focusNoteList()
            delegate?.reviewViewDidChange(self)
        } catch {
            movingNoteID = nil
            handle(error)
        }
    }

    @objc private func markFixed() {
        guard session.isViewingCurrentRound, let id = session.selectedNoteID else { return }
        let description: String
        switch promptFixDescription() {
        case .cancel:
            return
        case .skip:
            description = ""
        case .save(let text):
            description = text
        }
        movingNoteID = id
        movingFromY = noteList.rowY(for: id)
        do {
            try session.markFixed(noteID: id, fixDescription: description)
            reload()
            focusNoteList()
            delegate?.reviewViewDidChange(self)
        } catch {
            movingNoteID = nil
            handle(error)
        }
    }

    @objc private func addNoteClicked() {
        beginAddNote()
    }

    func startNextRoundFromMenu() {
        startNextRound()
    }

    func markFixedFromMenu() {
        markFixed()
    }

    func markStillOpenFromMenu() {
        markStillOpen()
    }

    @objc private func saveNote() {
        guard session.isViewingCurrentRound else { return }
        do {
            try session.addNote(location: formLocation.stringValue, text: formText.string)
            addingNote = false
            reload()
            delegate?.reviewViewDidChange(self)
        } catch {
            handle(error)
        }
    }

    @objc private func cancelAddNote() {
        addingNote = false
        reloadVisible()
        focusNoteList()
    }

    @objc private func retrySave() {
        session.retrySave()
        if session.lastSaveError == nil {
            saveBanner.isHidden = true
            view.needsLayout = true
        }
    }

    private func handle(_ error: Error) {
        if session.lastSaveError != nil {
            saveBanner.isHidden = false
            view.needsLayout = true
        }
        showError(error.localizedDescription)
    }
}

private final class StateMarkView: NSView {
    var state: NoteState = .unchecked { didSet { needsDisplay = true } }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let side = StateMark.size
        let rect = NSRect(
            x: (bounds.width - side) / 2,
            y: (bounds.height - side) / 2,
            width: side,
            height: side
        )
        StateMark.draw(state, in: rect)
    }
}

private final class ProjectSwitcherView: FlippedView {
    weak var owner: ReviewViewController?

    override func draw(_ dirtyRect: NSRect) {
        guard let owner else { return }
        for (index, project) in owner.session.projects.enumerated() {
            let row = NSRect(x: 10, y: CGFloat(index) * 58, width: bounds.width - 20, height: 52)
            let selected = project.id == owner.session.currentProjectID
            if selected {
                Theme.selection.setFill()
                row.fill()
            }
            let name = NSAttributedString(
                string: project.name,
                attributes: [
                    .font: Theme.titleFont(),
                    .foregroundColor: Theme.primary
                ]
            )
            name.draw(in: NSRect(x: row.minX + 12, y: row.minY + 8, width: row.width - 64, height: 18))
            let count = NSAttributedString(
                string: String(format: "%02d", project.openCount),
                attributes: [
                    .font: Theme.roundFontMedium(),
                    .foregroundColor: Theme.primary
                ]
            )
            let countSize = count.size()
            count.draw(at: NSPoint(x: row.maxX - 12 - countSize.width, y: row.minY + 10))
            let meta = NSAttributedString(
                string: project.currentRound.label,
                attributes: [
                    .font: Theme.roundFont(),
                    .foregroundColor: Theme.secondary
                ]
            )
            meta.draw(at: NSPoint(x: row.minX + 12, y: row.minY + 28))
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let owner else { return }
        let point = convert(event.locationInWindow, from: nil)
        let index = Int(point.y / 58)
        guard owner.session.projects.indices.contains(index) else { return }
        owner.openProject(owner.session.projects[index].id)
    }
}

private final class NoteListView: FlippedView {
    weak var owner: ReviewViewController?
    var fixedCollapsed = true
    private var animatedID: UUID?
    private var animatedOffset: CGFloat = 0

    override var acceptsFirstResponder: Bool { true }
    override var focusRingType: NSFocusRingType {
        get { .none }
        set { }
    }

    override func becomeFirstResponder() -> Bool {
        let ok = super.becomeFirstResponder()
        needsDisplay = true
        return ok
    }

    override func resignFirstResponder() -> Bool {
        let ok = super.resignFirstResponder()
        needsDisplay = true
        return ok
    }

    override func keyDown(with event: NSEvent) {
        if owner?.handleKey(event) != true {
            super.keyDown(with: event)
        }
    }

    func contentHeight(for notes: [NoteSnapshot]) -> CGFloat {
        layout(notes: notes).height
    }

    func rowY(for id: UUID) -> CGFloat? {
        guard let owner, let notes = owner.session.viewingRound?.notes else { return nil }
        return layout(notes: notes).rows.first { $0.note.id == id }?.y
    }

    func animateRow(id: UUID, from: CGFloat, to: CGFloat) {
        animatedID = id
        animatedOffset = from - to
        needsDisplay = true
        Theme.animate(Theme.reviewDuration) {
            self.animator().animatedOffsetValue = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Theme.reviewDuration) {
            self.animatedID = nil
            self.animatedOffset = 0
            self.needsDisplay = true
        }
    }

    @objc dynamic var animatedOffsetValue: CGFloat {
        get { animatedOffset }
        set {
            animatedOffset = newValue
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let owner, let notes = owner.session.viewingRound?.notes else { return }
        let plan = layout(notes: notes)
        var lastHeader = ""
        for row in plan.rows {
            if row.header != lastHeader {
                lastHeader = row.header
                drawHeader(row.header, count: row.headerCount, state: row.note.state, y: row.headerY)
            }
            var rowY = row.y
            if row.note.id == animatedID {
                rowY += animatedOffset
            }
            drawNote(row.note, y: rowY, owner: owner)
        }
        if plan.collapsedFixedCount > 0 {
            drawHeader("Fixed", count: plan.collapsedFixedCount, state: .fixed, y: plan.collapsedHeaderY)
        }
    }

    private func drawHeader(_ title: String, count: Int, state: NoteState, y: CGFloat) {
        StateMark.draw(state, in: NSRect(x: 28, y: y + 8, width: StateMark.size, height: StateMark.size))
        Theme.smallCaps(title).draw(at: NSPoint(x: 44, y: y + 6))
        let countText = NSAttributedString(
            string: String(format: "%02d", count),
            attributes: [
                .font: Theme.roundFont(),
                .foregroundColor: Theme.secondary
            ]
        )
        let countSize = countText.size()
        countText.draw(at: NSPoint(x: bounds.width - 28 - countSize.width, y: y + 6))
    }

    private func drawNote(_ note: NoteSnapshot, y: CGFloat, owner: ReviewViewController) {
        let row = NSRect(x: 16, y: y, width: bounds.width - 32, height: 76)
        let selected = note.id == owner.session.selectedNoteID
        if selected {
            Theme.selection.setFill()
            NSBezierPath(roundedRect: row, xRadius: 2, yRadius: 2).fill()
        }
        if selected && window?.firstResponder === self {
            Theme.primary.setStroke()
            let hair = Theme.hairlineWidth(for: self)
            let ring = NSBezierPath(roundedRect: row.insetBy(dx: hair / 2, dy: hair / 2), xRadius: 2, yRadius: 2)
            ring.lineWidth = hair
            ring.stroke()
        }
        StateMark.draw(note.state, in: NSRect(x: row.minX + 12, y: row.minY + 12, width: StateMark.size, height: StateMark.size))
        let location = note.trimmedLocation.isEmpty ? "No location" : note.trimmedLocation
        NSAttributedString(
            string: location,
            attributes: [
                .font: Theme.roundFont(),
                .foregroundColor: Theme.secondary
            ]
        ).draw(at: NSPoint(x: row.minX + 30, y: row.minY + 10))
        if let project = owner.session.currentProject,
           let origin = ReviewLogic.carriedFromLabel(for: note.id, in: project, viewingRoundIndex: owner.session.viewingRoundIndex) {
            let from = NSAttributedString(
                string: "from \(origin)",
                attributes: [
                    .font: Theme.roundFont(),
                    .foregroundColor: Theme.secondary
                ]
            )
            let size = from.size()
            from.draw(at: NSPoint(x: row.maxX - 14 - size.width, y: row.minY + 10))
        }
        (note.text as NSString).draw(
            with: NSRect(x: row.minX + 30, y: row.minY + 30, width: row.width - 44, height: 38),
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            attributes: [
                .font: Theme.noteFont(),
                .foregroundColor: Theme.primary
            ]
        )
    }

    override func mouseDown(with event: NSEvent) {
        guard let owner, let notes = owner.session.viewingRound?.notes else { return }
        window?.makeFirstResponder(self)
        let point = convert(event.locationInWindow, from: nil)
        let plan = layout(notes: notes)
        if plan.collapsedFixedCount > 0 {
            let header = NSRect(x: 16, y: plan.collapsedHeaderY, width: bounds.width - 32, height: 28)
            if header.contains(point) {
                owner.toggleFixedGroup()
                return
            }
        }
        var seen = Set<String>()
        for row in plan.rows {
            if seen.insert(row.header).inserted {
                let header = NSRect(x: 16, y: row.headerY, width: bounds.width - 32, height: 28)
                if header.contains(point), row.header == "Fixed" {
                    owner.toggleFixedGroup()
                    return
                }
            }
            let rect = NSRect(x: 16, y: row.y, width: bounds.width - 32, height: 76)
            if rect.contains(point) {
                owner.selectNote(row.note.id)
                return
            }
        }
    }

    private struct Row {
        var header: String
        var headerCount: Int
        var headerY: CGFloat
        var note: NoteSnapshot
        var y: CGFloat
    }

    private struct Plan {
        var rows: [Row]
        var height: CGFloat
        var collapsedFixedCount: Int
        var collapsedHeaderY: CGFloat
    }

    private func layout(notes: [NoteSnapshot]) -> Plan {
        let groups = ReviewLogic.grouped(notes)
        let hideFixed = fixedCollapsed && owner?.session.selectedNote?.state != .fixed
        var rows: [Row] = []
        var y: CGFloat = 12
        func append(_ title: String, _ state: NoteState, _ notes: [NoteSnapshot]) {
            guard !notes.isEmpty else { return }
            let headerY = y
            y += 32
            for note in notes {
                rows.append(Row(header: title, headerCount: notes.count, headerY: headerY, note: note, y: y))
                y += 80
            }
            y += 8
        }
        append("Unchecked", .unchecked, groups.unchecked)
        append("Open", .open, groups.open)
        var collapsedCount = 0
        var collapsedY: CGFloat = 0
        if hideFixed {
            collapsedCount = groups.fixed.count
            collapsedY = y
            if collapsedCount > 0 { y += 36 }
        } else {
            append("Fixed", .fixed, groups.fixed)
        }
        return Plan(rows: rows, height: y + 12, collapsedFixedCount: collapsedCount, collapsedHeaderY: collapsedY)
    }
}

private final class HistoryListView: FlippedView {
    var entries: [HistoryEntry] = [] {
        didSet { needsDisplay = true }
    }

    func contentHeight(width: CGFloat) -> CGFloat {
        guard !entries.isEmpty else { return 8 }
        return entries.enumerated().reduce(0) { $0 + height(of: $1.element, index: $1.offset, width: width) } + 4
    }

    private var revisedTag: NSAttributedString {
        NSAttributedString(
            string: "revised",
            attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular),
                .foregroundColor: Theme.secondary
            ]
        )
    }

    private func textWidth(width: CGFloat, revised: Bool) -> CGFloat {
        let base = max(width - 16, 1)
        guard revised else { return base }
        return max(base - ceil(revisedTag.size().width) - 10, 1)
    }

    private func height(of entry: HistoryEntry, index: Int, width: CGFloat) -> CGFloat {
        let revised = ReviewLogic.wordingChanged(in: entries, at: index)
        let line = ReviewLogic.historyLine(for: entry, revised: false)
        let wrap = textWidth(width: width, revised: revised)
        let textHeight = (line as NSString).boundingRect(
            with: NSSize(width: wrap, height: 240),
            options: [.usesLineFragmentOrigin],
            attributes: [.font: Theme.bodyFont()]
        ).height
        let fix = entry.snapshot.state == .fixed ? (entry.snapshot.fixDescription ?? "") : ""
        let fixHeight = fix.isEmpty ? 0 : (fix as NSString).boundingRect(
            with: NSSize(width: max(width - 16, 1), height: 120),
            options: [.usesLineFragmentOrigin],
            attributes: [.font: Theme.bodyFont()]
        ).height + 6
        return 8 + ceil(textHeight) + fixHeight + 10
    }

    override func draw(_ dirtyRect: NSRect) {
        var y: CGFloat = 0
        for (index, entry) in entries.enumerated() {
            let revised = ReviewLogic.wordingChanged(in: entries, at: index)
            StateMark.draw(entry.snapshot.state, in: NSRect(x: 0, y: y + 3, width: StateMark.size, height: StateMark.size))
            let line = ReviewLogic.historyLine(for: entry, revised: false)
            let wrap = textWidth(width: bounds.width, revised: revised)
            let style = NSMutableParagraphStyle()
            style.lineBreakMode = .byWordWrapping
            let textRect = NSRect(x: 16, y: y, width: wrap, height: 160)
            (line as NSString).draw(
                with: textRect,
                options: [.usesLineFragmentOrigin],
                attributes: [
                    .font: Theme.bodyFont(),
                    .foregroundColor: Theme.primary,
                    .paragraphStyle: style
                ]
            )
            if revised {
                let tag = revisedTag
                let tagSize = tag.size()
                tag.draw(at: NSPoint(x: bounds.width - ceil(tagSize.width), y: y + 1))
            }
            let textHeight = (line as NSString).boundingRect(
                with: NSSize(width: wrap, height: 240),
                options: [.usesLineFragmentOrigin],
                attributes: [.font: Theme.bodyFont()]
            ).height
            if entry.snapshot.state == .fixed, let fix = entry.snapshot.fixDescription, !fix.isEmpty {
                ("What changed: \(fix)" as NSString).draw(
                    with: NSRect(x: 16, y: y + ceil(textHeight) + 2, width: max(bounds.width - 16, 1), height: 80),
                    options: [.usesLineFragmentOrigin],
                    attributes: [
                        .font: Theme.bodyFont(),
                        .foregroundColor: Theme.secondary
                    ]
                )
            }
            y += height(of: entry, index: index, width: bounds.width)
        }
    }
}
