import Foundation

enum SessionError: LocalizedError, Equatable {
    case noProject
    case readOnly
    case emptyNote
    case missingNote
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .noProject:
            return "No project is open."
        case .readOnly:
            return "This round is read only."
        case .emptyNote:
            return "A note needs text."
        case .missingNote:
            return "That note is not in this round."
        case .saveFailed(let message):
            return message
        }
    }
}

final class Session: NSObject {
    let store: Store
    private(set) var projects: [Project] = []
    var currentProjectID: UUID?
    var viewingRoundIndex: Int = 0
    var selectedNoteID: UUID?
    var lastSaveError: String?
    var pendingRetry: (() -> Void)?
    let undoManager = UndoManager()

    init(store: Store) {
        self.store = store
        super.init()
    }

    var currentProject: Project? {
        guard let currentProjectID else { return nil }
        return projects.first { $0.id == currentProjectID }
    }

    var viewingRound: Round? {
        guard let project = currentProject, project.rounds.indices.contains(viewingRoundIndex) else { return nil }
        return project.rounds[viewingRoundIndex]
    }

    var isViewingCurrentRound: Bool {
        guard let project = currentProject else { return false }
        return viewingRoundIndex == project.currentIndex
    }

    var selectedNote: NoteSnapshot? {
        guard let selectedNoteID else { return nil }
        return viewingRound?.note(id: selectedNoteID)
    }

    func load(seedSamplesIfEmpty: Bool) throws {
        try store.prepare()
        if seedSamplesIfEmpty, try store.isEmpty() {
            try Samples.install(into: store, replacingExisting: false)
        }
        projects = try store.loadAll()
        lastSaveError = nil
        pendingRetry = nil
    }

    func reloadFromDisk() throws {
        let keepProject = currentProjectID
        let keepRound = viewingRoundIndex
        let keepNote = selectedNoteID
        projects = try store.loadAll()
        if let keepProject, projects.contains(where: { $0.id == keepProject }) {
            currentProjectID = keepProject
            if let project = currentProject {
                viewingRoundIndex = min(keepRound, project.currentIndex)
                if let keepNote, viewingRound?.note(id: keepNote) != nil {
                    selectedNoteID = keepNote
                } else {
                    selectedNoteID = viewingRound.flatMap(ReviewLogic.selectionOnOpen)
                }
            }
        } else {
            currentProjectID = nil
            viewingRoundIndex = 0
            selectedNoteID = nil
        }
    }

    @discardableResult
    func createProject(name: String, firstRoundLabel: String) throws -> Project {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLabel = firstRoundLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, !trimmedLabel.isEmpty else {
            throw SessionError.emptyNote
        }
        let project = Project(
            id: UUID(),
            name: trimmedName,
            rounds: [Round(id: UUID(), label: trimmedLabel, createdAt: Date(), notes: [])]
        )
        try persist(project)
        openProject(project.id)
        return project
    }

    func openProject(_ id: UUID) {
        guard let project = projects.first(where: { $0.id == id }) else { return }
        currentProjectID = id
        viewingRoundIndex = project.currentIndex
        selectedNoteID = ReviewLogic.selectionOnOpen(in: project.currentRound)
    }

    func closeProject() {
        currentProjectID = nil
        viewingRoundIndex = 0
        selectedNoteID = nil
    }

    func viewRound(_ index: Int) {
        guard let project = currentProject, project.rounds.indices.contains(index) else { return }
        viewingRoundIndex = index
        if let selectedNoteID, project.rounds[index].note(id: selectedNoteID) != nil {
            return
        }
        selectedNoteID = ReviewLogic.selectionOnOpen(in: project.rounds[index])
    }

    func returnToCurrentRound() {
        guard let project = currentProject else { return }
        viewRound(project.currentIndex)
    }

    func selectNote(_ id: UUID?) {
        selectedNoteID = id
    }

    @discardableResult
    func addNote(location: String, text: String) throws -> NoteSnapshot {
        try requireCurrentRound()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SessionError.emptyNote }
        let snapshot = NoteSnapshot(
            id: UUID(),
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            text: trimmed,
            state: .open,
            fixDescription: nil
        )
        recordUndo("Add Note")
        try updateCurrentProject { project in
            project.currentRound.notes.append(snapshot)
        }
        selectedNoteID = snapshot.id
        return snapshot
    }

    func markFixed(noteID: UUID, fixDescription: String) throws {
        try requireCurrentRound()
        let fix = fixDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        recordUndo("Mark Fixed")
        try updateNote(noteID) { note in
            note.state = .fixed
            note.fixDescription = fix.isEmpty ? nil : fix
        }
        if let round = currentProject?.currentRound {
            selectedNoteID = ReviewLogic.nextUnchecked(after: noteID, in: round)
        }
    }

    func markStillOpen(noteID: UUID, updatedText: String, location: String) throws {
        try requireCurrentRound()
        let trimmed = updatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SessionError.emptyNote }
        recordUndo("Still Open")
        try updateNote(noteID) { note in
            note.state = .open
            note.text = trimmed
            note.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
            note.fixDescription = nil
        }
        if let round = currentProject?.currentRound {
            selectedNoteID = ReviewLogic.nextUnchecked(after: noteID, in: round)
        }
    }

    func startNextRound(label: String) throws {
        try requireCurrentRound()
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SessionError.emptyNote }
        guard let project = currentProject else { throw SessionError.noProject }
        let next = ReviewLogic.carryForward(from: project.currentRound, label: trimmed)
        recordUndo("Start Next Round")
        try updateCurrentProject { project in
            project.rounds.append(next)
        }
        viewingRoundIndex = currentProject?.currentIndex ?? 0
        selectedNoteID = viewingRound.flatMap(ReviewLogic.selectionOnOpen)
    }

    func renameProject(_ name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SessionError.emptyNote }
        try updateCurrentProject { project in
            project.name = trimmed
        }
    }

    func renameRound(index: Int, label: String) throws {
        guard let project = currentProject else { throw SessionError.noProject }
        guard project.rounds.indices.contains(index) else { throw SessionError.missingNote }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw SessionError.emptyNote }
        try updateProject(project.id) { project in
            project.rounds[index].label = trimmed
        }
    }

    func deleteCurrentProject() throws {
        guard let id = currentProjectID else { throw SessionError.noProject }
        try deleteProject(id)
    }

    func deleteProject(_ id: UUID) throws {
        do {
            try store.delete(id)
        } catch {
            lastSaveError = error.localizedDescription
            throw SessionError.saveFailed(error.localizedDescription)
        }
        projects.removeAll { $0.id == id }
        if currentProjectID == id {
            closeProject()
        }
        lastSaveError = nil
        pendingRetry = nil
    }

    func exportCurrent(to url: URL) throws {
        guard let project = currentProject else { throw SessionError.noProject }
        try store.export(project, to: url)
    }

    @discardableResult
    func importProject(from url: URL) throws -> Project {
        let imported = try store.importProject(from: url)
        projects = try store.loadAll()
        openProject(imported.id)
        return imported
    }

    func resetSamples() throws {
        try Samples.install(into: store, replacingExisting: true)
        projects = try store.loadAll()
        if let currentProjectID, projects.contains(where: { $0.id == currentProjectID }) {
            openProject(currentProjectID)
        } else {
            closeProject()
        }
    }

    func retrySave() {
        pendingRetry?()
    }

    func undoLastReview() {
        undoManager.undo()
    }

    private struct ReviewUndo {
        var project: Project
        var selectedNoteID: UUID?
        var viewingRoundIndex: Int
        var name: String
    }

    private func recordUndo(_ name: String) {
        guard let project = currentProject else { return }
        let record = ReviewUndo(
            project: project,
            selectedNoteID: selectedNoteID,
            viewingRoundIndex: viewingRoundIndex,
            name: name
        )
        undoManager.registerUndo(withTarget: self) { session in
            session.restoreUndo(record)
        }
        undoManager.setActionName(name)
    }

    private func restoreUndo(_ record: ReviewUndo) {
        if let current = projects.first(where: { $0.id == record.project.id }) {
            let redo = ReviewUndo(
                project: current,
                selectedNoteID: selectedNoteID,
                viewingRoundIndex: viewingRoundIndex,
                name: record.name
            )
            undoManager.registerUndo(withTarget: self) { session in
                session.restoreUndo(redo)
            }
            undoManager.setActionName(record.name)
        }
        do {
            try persist(record.project)
            currentProjectID = record.project.id
            viewingRoundIndex = min(record.viewingRoundIndex, record.project.currentIndex)
            selectedNoteID = record.selectedNoteID
        } catch {
            lastSaveError = error.localizedDescription
        }
    }

    private func requireCurrentRound() throws {
        guard currentProject != nil else { throw SessionError.noProject }
        guard isViewingCurrentRound else { throw SessionError.readOnly }
    }

    private func updateNote(_ id: UUID, mutate: (inout NoteSnapshot) -> Void) throws {
        guard var project = currentProject else { throw SessionError.noProject }
        guard var note = project.currentRound.note(id: id) else { throw SessionError.missingNote }
        mutate(&note)
        project.currentRound.replace(note)
        try persist(project)
    }

    private func updateCurrentProject(_ mutate: (inout Project) -> Void) throws {
        guard let id = currentProjectID else { throw SessionError.noProject }
        try updateProject(id, mutate: mutate)
    }

    private func updateProject(_ id: UUID, mutate: (inout Project) -> Void) throws {
        guard var project = projects.first(where: { $0.id == id }) else { throw SessionError.noProject }
        mutate(&project)
        try persist(project)
    }

    private func persist(_ project: Project) throws {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index] = project
        } else {
            projects.append(project)
            projects.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
        do {
            try store.save(project)
            lastSaveError = nil
            pendingRetry = nil
        } catch {
            lastSaveError = error.localizedDescription
            pendingRetry = { [weak self] in
                try? self?.store.save(project)
                if self?.store.lastError == nil {
                    self?.lastSaveError = nil
                    self?.pendingRetry = nil
                }
            }
            throw SessionError.saveFailed(error.localizedDescription)
        }
    }
}
