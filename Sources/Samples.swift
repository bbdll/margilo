import Foundation

enum Samples {
    static let festivalID = UUID(uuidString: "AAAAAAAA-0001-4000-8000-000000000001")!
    static let menuID = UUID(uuidString: "AAAAAAAA-0001-4000-8000-000000000002")!
    static let catalogueID = UUID(uuidString: "AAAAAAAA-0001-4000-8000-000000000003")!

    static var allIDs: [UUID] { [festivalID, menuID, catalogueID] }

    static func projects() -> [Project] {
        [festivalMap(), menu(), catalogue()]
    }

    static func install(into store: Store, replacingExisting: Bool) throws {
        if replacingExisting {
            for id in allIDs {
                try store.delete(id)
            }
        }
        let existing = Set((try store.loadAll()).map(\.id))
        for project in projects() where replacingExisting || !existing.contains(project.id) {
            try store.save(project)
        }
    }

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = 10
        return components.date ?? Date()
    }

    private static func note(
        _ id: String,
        location: String,
        text: String,
        state: NoteState,
        fix: String? = nil
    ) -> NoteSnapshot {
        NoteSnapshot(
            id: UUID(uuidString: id)!,
            location: location,
            text: text,
            state: state,
            fixDescription: fix
        )
    }

    private static func festivalMap() -> Project {
        let fold = "B1111111-0001-4000-8000-000000000001"
        let north = "B1111111-0001-4000-8000-000000000002"
        let grid = "B1111111-0001-4000-8000-000000000003"
        let scale = "B1111111-0001-4000-8000-000000000004"
        let title = "B1111111-0001-4000-8000-000000000005"
        let ferry = "B1111111-0001-4000-8000-000000000006"
        let cycle = "B1111111-0001-4000-8000-000000000007"

        let proof1 = Round(
            id: UUID(uuidString: "C1111111-0001-4000-8000-000000000001")!,
            label: "Proof 1",
            createdAt: date(2026, 11, 4),
            notes: [
                note(fold, location: "Panel C", text: "The fold cuts through the street name on Harbour Road.", state: .open),
                note(north, location: "Legend", text: "The north arrow sits on the park label and hides the type.", state: .open),
                note(grid, location: "Index", text: "Grid B4 is missing from the key.", state: .open),
                note(title, location: "Cover", text: "The festival title sits 2 mm outside the live area.", state: .open)
            ]
        )
        let proof2 = Round(
            id: UUID(uuidString: "C1111111-0001-4000-8000-000000000002")!,
            label: "Proof 2",
            createdAt: date(2026, 11, 18),
            notes: [
                note(fold, location: "Panel C", text: "The fold still clips the last two letters of Harbour Road.", state: .open),
                note(north, location: "Legend", text: "The north arrow still overlaps the park label.", state: .open),
                note(grid, location: "Index", text: "Grid B4 is missing from the key.", state: .fixed, fix: "Added B4 to the key and aligned the grid letters."),
                note(title, location: "Cover", text: "The festival title sits 2 mm outside the live area.", state: .fixed, fix: "Moved the title 4 mm down and in from the trim."),
                note(scale, location: "Legend", text: "The scale bar is marked in miles. The brief asks for kilometres.", state: .open),
                note(ferry, location: "Panel A", text: "Saturday ferry times do not match the published timetable.", state: .open)
            ]
        )
        let proof3 = Round(
            id: UUID(uuidString: "C1111111-0001-4000-8000-000000000003")!,
            label: "Proof 3",
            createdAt: date(2026, 12, 9),
            notes: [
                note(fold, location: "Panel C", text: "The fold still clips the last two letters of Harbour Road.", state: .unchecked),
                note(north, location: "Legend", text: "The north arrow still overlaps the park label.", state: .unchecked),
                note(scale, location: "Legend", text: "The scale bar is marked in miles. The brief asks for kilometres.", state: .open),
                note(ferry, location: "Panel A", text: "Saturday ferry times do not match the published timetable.", state: .fixed, fix: "Replaced the Saturday column with the harbour timetable."),
                note(cycle, location: "Panel D", text: "The cycle path uses the same blue as the river.", state: .open)
            ]
        )
        return Project(id: festivalID, name: "Festival map", rounds: [proof1, proof2, proof3])
    }

    private static func menu() -> Project {
        let allergens = "B2222222-0001-4000-8000-000000000001"
        let price = "B2222222-0001-4000-8000-000000000002"
        let hours = "B2222222-0001-4000-8000-000000000003"
        let wine = "B2222222-0001-4000-8000-000000000004"

        let proof1 = Round(
            id: UUID(uuidString: "C2222222-0001-4000-8000-000000000001")!,
            label: "Proof 1",
            createdAt: date(2026, 11, 21),
            notes: [
                note(allergens, location: "Starters", text: "The allergen marks are set in 6 pt and will not hold on uncoated stock.", state: .open),
                note(price, location: "Mains", text: "Sea bass is listed at 28. The kitchen sheet says 32.", state: .open),
                note(hours, location: "Back", text: "Sunday hours still show the summer close.", state: .open)
            ]
        )
        let proof2 = Round(
            id: UUID(uuidString: "C2222222-0001-4000-8000-000000000002")!,
            label: "Proof 2",
            createdAt: date(2026, 12, 6),
            notes: [
                note(allergens, location: "Starters", text: "The allergen marks are set in 6 pt and will not hold on uncoated stock.", state: .unchecked),
                note(price, location: "Mains", text: "Sea bass is listed at 28. The kitchen sheet says 32.", state: .fixed, fix: "Set the sea bass price to 32."),
                note(hours, location: "Back", text: "Sunday hours still show the summer close.", state: .open),
                note(wine, location: "Wine", text: "The house red is missing its vintage.", state: .open)
            ]
        )
        return Project(id: menuID, name: "Winter menu", rounds: [proof1, proof2])
    }

    private static func catalogue() -> Project {
        let proof1 = Round(
            id: UUID(uuidString: "C3333333-0001-4000-8000-000000000001")!,
            label: "Proof 1",
            createdAt: date(2026, 12, 14),
            notes: [
                note("B3333333-0001-4000-8000-000000000001", location: "Page 4", text: "The chair photograph is soft at the front leg.", state: .open),
                note("B3333333-0001-4000-8000-000000000002", location: "Page 7", text: "The oak finish is named twice, once as Natural and once as Clear.", state: .open),
                note("B3333333-0001-4000-8000-000000000003", location: "Spine", text: "The spine type sits 1 mm off centre toward the front cover.", state: .open)
            ]
        )
        return Project(id: catalogueID, name: "Spring catalogue", rounds: [proof1])
    }
}
