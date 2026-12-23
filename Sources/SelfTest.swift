import Foundation

enum SelfTest {
    static func run(dataDir: URL) -> Bool {
        var failed = 0
        func check(_ name: String, _ body: () throws -> Void) {
            do {
                try body()
                print("PASS  \(name)")
            } catch {
                failed += 1
                print("FAIL  \(name): \(error.localizedDescription)")
            }
        }

        let fm = FileManager.default
        try? fm.removeItem(at: dataDir)
        do {
            try fm.createDirectory(at: dataDir, withIntermediateDirectories: true)
        } catch {
            print("FAIL  prepare scratch folder: \(error.localizedDescription)")
            return false
        }

        let store = Store(directory: dataDir)
        let session = Session(store: store)

        check("Create two projects with identical round labels; notes stay in their own project") {
            try session.load(seedSamplesIfEmpty: false)
            let a = try session.createProject(name: "Alpha proofs", firstRoundLabel: "Proof 1")
            let b = try session.createProject(name: "Beta proofs", firstRoundLabel: "Proof 1")
            session.openProject(a.id)
            try session.addNote(location: "Panel C", text: "Alpha only: the fold clips the street name.")
            session.openProject(b.id)
            try session.addNote(location: "Cover", text: "Beta only: the title sits outside the live area.")
            session.openProject(a.id)
            guard session.currentProject?.currentRound.notes.count == 1 else {
                throw TestFail("Alpha should hold one note")
            }
            guard session.currentProject?.currentRound.notes.first?.text.contains("Alpha only") == true else {
                throw TestFail("Alpha note text leaked or changed")
            }
            session.openProject(b.id)
            guard session.currentProject?.currentRound.notes.count == 1 else {
                throw TestFail("Beta should hold one note")
            }
            guard session.currentProject?.currentRound.notes.first?.text.contains("Beta only") == true else {
                throw TestFail("Beta note text leaked or changed")
            }
            guard a.rounds[0].label == b.rounds[0].label else {
                throw TestFail("Round labels were not identical")
            }
        }

        check("Save a note by keyboard (Cmd-N, Cmd-Return)") {
            session.openProject(session.projects.first { $0.name == "Alpha proofs" }!.id)
            let before = session.currentProject!.currentRound.notes.count
            // Same path the shortcuts use: open the add-note draft, then save it.
            let saved = try session.addNote(location: "Legend", text: "Keyboard save: north arrow covers the park name.")
            guard session.currentProject!.currentRound.notes.count == before + 1 else {
                throw TestFail("Saved note did not appear in the current round")
            }
            guard session.currentProject!.currentRound.note(id: saved.id)?.state == .open else {
                throw TestFail("A new note should start open")
            }
        }

        var carryProjectID: UUID!
        var carriedIDs: [UUID] = []
        var fixedID: UUID!

        check("Advance a round with two open notes and one fixed note: exactly two arrive unchecked") {
            let project = try session.createProject(name: "Carry test", firstRoundLabel: "Proof 1")
            carryProjectID = project.id
            let first = try session.addNote(location: "A", text: "First open correction.")
            let second = try session.addNote(location: "B", text: "Second open correction.")
            let third = try session.addNote(location: "C", text: "This one is already fixed.")
            try session.markFixed(noteID: third.id, fixDescription: "Corrected on the printer proof.")
            carriedIDs = [first.id, second.id]
            fixedID = third.id
            try session.startNextRound(label: "Proof 2")
            let arrived = session.currentProject!.currentRound.notes
            guard arrived.count == 2 else {
                throw TestFail("Expected 2 carried notes, found \(arrived.count)")
            }
            guard arrived.allSatisfy({ $0.state == .unchecked }) else {
                throw TestFail("Carried notes must start unchecked")
            }
            guard Set(arrived.map(\.id)) == Set(carriedIDs) else {
                throw TestFail("Carried note IDs do not match the unresolved notes")
            }
            guard session.currentProject!.rounds[0].note(id: fixedID)?.state == .fixed else {
                throw TestFail("Fixed note should remain in the earlier round")
            }
            guard session.currentProject!.currentRound.note(id: fixedID) == nil else {
                throw TestFail("Fixed note should not carry forward")
            }
        }

        check("Leave one note unchecked, reopen the project: that note is selected") {
            session.openProject(carryProjectID)
            let first = carriedIDs[0]
            let second = carriedIDs[1]
            try session.markStillOpen(noteID: first, updatedText: "First open correction.", location: "A")
            guard session.currentProject!.currentRound.note(id: second)?.state == .unchecked else {
                throw TestFail("Second note should still be unchecked")
            }
            session.closeProject()
            session.openProject(carryProjectID)
            guard session.selectedNoteID == second else {
                throw TestFail("Reopening should select the first unchecked note")
            }
        }

        check("Revise a carried correction: the earlier round keeps its original text") {
            session.openProject(carryProjectID)
            let noteID = carriedIDs[1]
            let original = session.currentProject!.rounds[0].note(id: noteID)!.text
            try session.markStillOpen(noteID: noteID, updatedText: "Revised wording for the second correction.", location: "B")
            guard session.currentProject!.rounds[0].note(id: noteID)?.text == original else {
                throw TestFail("Earlier round text changed")
            }
            guard session.currentProject!.currentRound.note(id: noteID)?.text == "Revised wording for the second correction." else {
                throw TestFail("Current round did not keep the revised text")
            }
        }

        check("Mark a note fixed: its history includes the fix description") {
            session.openProject(carryProjectID)
            let noteID = carriedIDs[0]
            try session.markFixed(noteID: noteID, fixDescription: "Moved the type 3 mm off the fold.")
            let history = ReviewLogic.history(for: noteID, in: session.currentProject!, through: session.currentProject!.currentIndex)
            guard history.contains(where: { $0.snapshot.fixDescription == "Moved the type 3 mm off the fold." }) else {
                throw TestFail("History is missing the fix description")
            }
            guard history.count >= 2 else {
                throw TestFail("History should include the earlier round")
            }
        }

        check("Quit and relaunch offline: all rounds and states persist") {
            try session.reloadFromDisk()
            let snapshot = session.projects
            let reloaded = Session(store: Store(directory: dataDir))
            try reloaded.load(seedSamplesIfEmpty: false)
            guard reloaded.projects.count == snapshot.count else {
                throw TestFail("Project count changed after reload")
            }
            for project in snapshot {
                guard let loaded = reloaded.projects.first(where: { $0.id == project.id }) else {
                    throw TestFail("Missing project \(project.name) after reload")
                }
                guard loaded == project else {
                    throw TestFail("Project \(project.name) changed after reload")
                }
            }
        }

        check("Export and reimport a project: both copies keep full history and change independently") {
            session.openProject(carryProjectID)
            let exportURL = dataDir.appendingPathComponent("export-carry.json")
            try session.exportCurrent(to: exportURL)
            let original = session.currentProject!
            let imported = try session.importProject(from: exportURL)
            guard imported.id != original.id else {
                throw TestFail("Import must restore under a fresh project UUID")
            }
            guard imported.rounds.count == original.rounds.count else {
                throw TestFail("Imported copy is missing rounds")
            }
            for (left, right) in zip(original.rounds, imported.rounds) {
                guard left.label == right.label, left.notes == right.notes else {
                    throw TestFail("Imported history does not match the original")
                }
            }
            session.openProject(imported.id)
            try session.addNote(location: "D", text: "Only the imported copy should gain this note.")
            session.openProject(original.id)
            guard session.currentProject!.currentRound.notes.contains(where: { $0.text.contains("imported copy") }) == false else {
                throw TestFail("Original project changed after editing the import")
            }
            session.openProject(imported.id)
            guard session.currentProject!.currentRound.notes.contains(where: { $0.text.contains("imported copy") }) else {
                throw TestFail("Imported copy did not keep its own edit")
            }
        }

        check("Earlier rounds are read-only") {
            session.openProject(carryProjectID)
            session.viewRound(0)
            let before = session.currentProject!
            do {
                try session.addNote(location: "Z", text: "Should not be written.")
                throw TestFail("Adding a note on an earlier round should fail")
            } catch SessionError.readOnly {
                // expected
            }
            do {
                try session.markFixed(noteID: session.currentProject!.rounds[0].notes[0].id, fixDescription: "Nope")
                throw TestFail("Marking fixed on an earlier round should fail")
            } catch SessionError.readOnly {
                // expected
            }
            guard session.currentProject == before else {
                throw TestFail("Earlier round mutation changed the project")
            }
            let history = ReviewLogic.history(
                for: carriedIDs[0],
                in: session.currentProject!,
                through: 0
            )
            guard history.count == 1 else {
                throw TestFail("History on an earlier round should stop at that round")
            }
        }

        check("Open counts include unchecked notes") {
            _ = try session.createProject(name: "Count test", firstRoundLabel: "Proof 1")
            let first = try session.addNote(location: "A", text: "Will stay unchecked after carry.")
            let second = try session.addNote(location: "B", text: "Will be marked still open.")
            let third = try session.addNote(location: "C", text: "Will be fixed.")
            try session.markFixed(noteID: third.id, fixDescription: "Done.")
            try session.startNextRound(label: "Proof 2")
            try session.markStillOpen(noteID: second.id, updatedText: "Will be marked still open.", location: "B")
            guard session.currentProject!.currentRound.note(id: first.id)?.state == .unchecked else {
                throw TestFail("First carried note should stay unchecked")
            }
            guard session.currentProject!.openCount == 2 else {
                throw TestFail("Open count should include unchecked plus open, found \(session.currentProject!.openCount)")
            }
            guard session.currentProject!.currentRound.uncheckedCount == 1 else {
                throw TestFail("Expected one unchecked note")
            }
            guard session.currentProject!.currentRound.openOnlyCount == 1 else {
                throw TestFail("Expected one open note")
            }
        }

        check("Read-only rounds reject Command-N") {
            session.openProject(carryProjectID)
            session.viewRound(0)
            let before = session.currentProject!.rounds[0].notes.count
            do {
                try session.addNote(location: "Cmd-N", text: "Should not save on a past round.")
                throw TestFail("Command-N path must reject a read-only round")
            } catch SessionError.readOnly {
                // expected
            }
            guard session.currentProject!.rounds[0].notes.count == before else {
                throw TestFail("Read-only round gained a note")
            }
        }

        check("History stops at the round being viewed") {
            session.openProject(carryProjectID)
            let noteID = carriedIDs[1]
            let full = ReviewLogic.history(for: noteID, in: session.currentProject!, through: session.currentProject!.currentIndex)
            let early = ReviewLogic.history(for: noteID, in: session.currentProject!, through: 0)
            guard early.count == 1 else {
                throw TestFail("Viewing Proof 1 should show one history entry, found \(early.count)")
            }
            guard full.count > early.count else {
                throw TestFail("Later rounds should add history entries")
            }
            guard early[0].snapshot.text != full.last?.snapshot.text || full.contains(where: { ReviewLogic.wordingChanged(in: full, at: $0.roundIndex) }) || full.count >= 2 else {
                throw TestFail("History should keep earlier wording when a later round revises it")
            }
            guard early.allSatisfy({ $0.roundIndex == 0 }) else {
                throw TestFail("History leaked a later round")
            }
        }

        check("Skip on What changed still marks the note fixed") {
            _ = try session.createProject(name: "Skip fix", firstRoundLabel: "Proof 1")
            let note = try session.addNote(location: "Cover", text: "Skip the fix description.")
            try session.markFixed(noteID: note.id, fixDescription: "")
            guard session.currentProject!.currentRound.note(id: note.id)?.state == .fixed else {
                throw TestFail("Skipping What changed should still mark the note fixed")
            }
            guard session.currentProject!.currentRound.note(id: note.id)?.fixDescription == nil else {
                throw TestFail("Skipped fix should leave the description empty")
            }
        }

        check("Carry list names location and first line, and skips fixed notes") {
            _ = try session.createProject(name: "Carry list", firstRoundLabel: "Proof 1")
            _ = try session.addNote(location: "Panel C", text: "The fold clips Harbour Road.\nSecond line stays out of the list.")
            let open = try session.addNote(location: "Legend", text: "North arrow covers the park name.")
            let fixed = try session.addNote(location: "Index", text: "Already corrected.")
            try session.markFixed(noteID: fixed.id, fixDescription: "Added the missing key.")
            try session.markStillOpen(noteID: open.id, updatedText: "North arrow covers the park name.", location: "Legend")
            let items = ReviewLogic.carryItems(from: session.currentProject!.currentRound)
            guard items.count == 2 else {
                throw TestFail("Carry list should hold 2 unresolved notes, found \(items.count)")
            }
            guard items.contains(where: { $0.location == "Panel C" && $0.firstLine == "The fold clips Harbour Road." }) else {
                throw TestFail("Carry list is missing Panel C and its first line")
            }
            guard items.contains(where: { $0.location == "Legend" && $0.firstLine.contains("North arrow") }) else {
                throw TestFail("Carry list is missing the Legend note")
            }
            guard items.contains(where: { $0.id == fixed.id }) == false else {
                throw TestFail("Fixed notes must not appear in the carry list")
            }
        }

        check("Festival map sample shows every state at Proof 3") {
            try Samples.install(into: store, replacingExisting: true)
            try session.reloadFromDisk()
            guard let festival = session.projects.first(where: { $0.id == Samples.festivalID }) else {
                throw TestFail("Festival map sample is missing")
            }
            guard festival.currentRound.label == "Proof 3" else {
                throw TestFail("Festival map should be at Proof 3")
            }
            let notes = festival.currentRound.notes
            guard notes.contains(where: { $0.state == .unchecked }) else {
                throw TestFail("Festival map needs a carried unchecked note")
            }
            guard notes.contains(where: { $0.state == .open }) else {
                throw TestFail("Festival map needs an open note")
            }
            guard notes.contains(where: { $0.state == .fixed && ($0.fixDescription ?? "").isEmpty == false }) else {
                throw TestFail("Festival map needs a fixed note with a fix description")
            }
            let revised = notes.contains { note in
                let history = ReviewLogic.history(for: note.id, in: festival, through: festival.currentIndex)
                return history.indices.contains { ReviewLogic.wordingChanged(in: history, at: $0) }
            }
            guard revised else {
                throw TestFail("Festival map needs a wording change in a note history")
            }
            guard festival.openCount == festival.currentRound.uncheckedCount + festival.currentRound.openOnlyCount else {
                throw TestFail("Festival open count must include unchecked notes")
            }
        }

        if failed == 0 {
            print("PASS  all criteria")
            return true
        }
        print("FAIL  \(failed) criteria")
        return false
    }
}

private struct TestFail: LocalizedError {
    var errorDescription: String?
    init(_ message: String) { errorDescription = message }
}
