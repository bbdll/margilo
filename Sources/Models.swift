import Foundation

enum NoteState: String, Codable, Equatable {
    case unchecked
    case open
    case fixed

    var isUnresolved: Bool { self != .fixed }

    var title: String {
        switch self {
        case .unchecked: return "Unchecked"
        case .open: return "Open"
        case .fixed: return "Fixed"
        }
    }
}

struct NoteSnapshot: Codable, Equatable, Identifiable {
    var id: UUID
    var location: String
    var text: String
    var state: NoteState
    var fixDescription: String?

    var trimmedLocation: String {
        location.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct Round: Codable, Equatable, Identifiable {
    var id: UUID
    var label: String
    var createdAt: Date
    var notes: [NoteSnapshot]

    var unresolvedNotes: [NoteSnapshot] {
        notes.filter(\.state.isUnresolved)
    }

    var uncheckedCount: Int { notes.filter { $0.state == .unchecked }.count }
    var openOnlyCount: Int { notes.filter { $0.state == .open }.count }
    var fixedCount: Int { notes.filter { $0.state == .fixed }.count }

    /// Unchecked plus Open. Used everywhere a count is labelled open.
    var openCount: Int { unresolvedNotes.count }

    func note(id: UUID) -> NoteSnapshot? {
        notes.first { $0.id == id }
    }

    mutating func replace(_ snapshot: NoteSnapshot) {
        if let index = notes.firstIndex(where: { $0.id == snapshot.id }) {
            notes[index] = snapshot
        }
    }
}

struct Project: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var rounds: [Round]

    var currentRound: Round {
        get { rounds[rounds.count - 1] }
        set { rounds[rounds.count - 1] = newValue }
    }

    var currentIndex: Int { rounds.count - 1 }

    var openCount: Int { currentRound.openCount }

    var lastUpdated: Date { currentRound.createdAt }

    func roundIndex(id: UUID) -> Int? {
        rounds.firstIndex { $0.id == id }
    }
}

struct HistoryEntry: Equatable {
    var roundIndex: Int
    var roundLabel: String
    var createdAt: Date
    var snapshot: NoteSnapshot
}

enum ProjectCoding {
    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.timeIntervalSince1970)
        }
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: value)
            }
            let string = try container.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: string) {
                return date
            }
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: string) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date")
        }
        return decoder
    }()
}

struct CarryItem: Equatable {
    var id: UUID
    var location: String
    var firstLine: String
}

enum ReviewLogic {
    static func firstLine(of text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let line = trimmed.split(whereSeparator: \.isNewline).first {
            return String(line)
        }
        return trimmed
    }

    static func notesToCarry(from round: Round) -> [NoteSnapshot] {
        var seen = Set<UUID>()
        return round.notes.filter { $0.state.isUnresolved && seen.insert($0.id).inserted }
    }

    static func carryItems(from round: Round) -> [CarryItem] {
        notesToCarry(from: round).map { note in
            CarryItem(
                id: note.id,
                location: note.trimmedLocation.isEmpty ? "No location" : note.trimmedLocation,
                firstLine: firstLine(of: note.text)
            )
        }
    }

    static func carriedFromLabel(for noteID: UUID, in project: Project, viewingRoundIndex: Int) -> String? {
        guard project.rounds.indices.contains(viewingRoundIndex), viewingRoundIndex > 0 else { return nil }
        guard project.rounds[viewingRoundIndex].note(id: noteID) != nil else { return nil }
        for index in stride(from: viewingRoundIndex - 1, through: 0, by: -1) {
            if project.rounds[index].note(id: noteID) != nil {
                return project.rounds[index].label
            }
        }
        return nil
    }

    static func wordingChanged(in entries: [HistoryEntry], at index: Int) -> Bool {
        guard index > 0, entries.indices.contains(index) else { return false }
        let previous = entries[index - 1].snapshot
        let current = entries[index].snapshot
        return previous.text != current.text || previous.location != current.location
    }

    static func historyLine(for entry: HistoryEntry, revised _: Bool) -> String {
        "\(entry.roundLabel) · \(entry.snapshot.state.title) · \(entry.snapshot.text)"
    }

    static func history(for noteID: UUID, in project: Project, through roundIndex: Int) -> [HistoryEntry] {
        let last = min(max(roundIndex, 0), project.rounds.count - 1)
        var entries: [HistoryEntry] = []
        for index in 0...last {
            let round = project.rounds[index]
            if let snapshot = round.note(id: noteID) {
                entries.append(
                    HistoryEntry(
                        roundIndex: index,
                        roundLabel: round.label,
                        createdAt: round.createdAt,
                        snapshot: snapshot
                    )
                )
            }
        }
        return entries
    }

    static func selectionOnOpen(in round: Round) -> UUID? {
        if let unchecked = round.notes.first(where: { $0.state == .unchecked }) {
            return unchecked.id
        }
        if let open = round.notes.first(where: { $0.state == .open }) {
            return open.id
        }
        return round.notes.first?.id
    }

    static func nextUnchecked(after noteID: UUID?, in round: Round) -> UUID? {
        let unchecked = round.notes.filter { $0.state == .unchecked }
        guard !unchecked.isEmpty else {
            return selectionOnOpen(in: round)
        }
        guard let noteID, let current = unchecked.firstIndex(where: { $0.id == noteID }) else {
            return unchecked.first?.id
        }
        let next = unchecked.index(after: current)
        if next < unchecked.endIndex {
            return unchecked[next].id
        }
        return unchecked.first?.id == noteID ? selectionOnOpen(in: round) : unchecked.first?.id
    }

    static func grouped(_ notes: [NoteSnapshot]) -> (unchecked: [NoteSnapshot], open: [NoteSnapshot], fixed: [NoteSnapshot]) {
        (
            notes.filter { $0.state == .unchecked },
            notes.filter { $0.state == .open },
            notes.filter { $0.state == .fixed }
        )
    }

    static func carryForward(from round: Round, label: String, createdAt: Date = Date()) -> Round {
        let carried = notesToCarry(from: round).map { note in
            NoteSnapshot(
                id: note.id,
                location: note.location,
                text: note.text,
                state: .unchecked,
                fixDescription: nil
            )
        }
        return Round(id: UUID(), label: label, createdAt: createdAt, notes: carried)
    }

    static func openNotesSummary(projectName: String, round: Round) -> String {
        let open = notesToCarry(from: round)
        var lines = [
            "\(projectName) · \(round.label)",
            "Open notes (\(String(format: "%02d", open.count)))",
            ""
        ]
        if open.isEmpty {
            lines.append("No open notes.")
        } else {
            for note in open {
                let location = note.trimmedLocation.isEmpty ? "No location" : note.trimmedLocation
                lines.append(location)
                lines.append(note.text)
                lines.append("")
            }
        }
        return lines.joined(separator: "\n")
    }

    static func defaultNextLabel(after label: String, roundCount: Int) -> String {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: " ")
        if let last = parts.last, let number = Int(last) {
            let prefix = parts.dropLast().joined(separator: " ")
            if prefix.isEmpty {
                return "\(number + 1)"
            }
            return "\(prefix) \(number + 1)"
        }
        return "Round \(roundCount + 1)"
    }
}

enum ImportError: LocalizedError {
    case unreadable
    case invalid(String)

    var errorDescription: String? {
        switch self {
        case .unreadable:
            return "The file could not be read as a Margilo project."
        case .invalid(let reason):
            return reason
        }
    }
}

enum ProjectImport {
    static func validate(_ data: Data) throws -> Project {
        let project: Project
        do {
            project = try ProjectCoding.decoder.decode(Project.self, from: data)
        } catch {
            throw ImportError.unreadable
        }
        let name = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            throw ImportError.invalid("The project has no name.")
        }
        if project.rounds.isEmpty {
            throw ImportError.invalid("The project has no rounds.")
        }
        for (index, round) in project.rounds.enumerated() {
            if round.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw ImportError.invalid("Round \(index + 1) has no label.")
            }
            var seen = Set<UUID>()
            for note in round.notes {
                if note.trimmedText.isEmpty {
                    throw ImportError.invalid("A note in \(round.label) has no text.")
                }
                if !seen.insert(note.id).inserted {
                    throw ImportError.invalid("Round \(round.label) repeats a note.")
                }
            }
        }
        return project
    }

    static func restored(_ project: Project) -> Project {
        var copy = project
        copy.id = UUID()
        copy.name = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return copy
    }
}
