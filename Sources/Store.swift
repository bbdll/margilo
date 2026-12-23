import Foundation

final class Store {
    let directory: URL
    private(set) var lastError: String?

    init(directory: URL) {
        self.directory = directory
    }

    static func defaultDirectory() -> URL {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return root.appendingPathComponent("Margilo", isDirectory: true)
    }

    func prepare() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func loadAll() throws -> [Project] {
        try prepare()
        let urls = try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        var projects: [Project] = []
        for url in urls where url.pathExtension.lowercased() == "json" {
            let data = try Data(contentsOf: url)
            let project = try ProjectCoding.decoder.decode(Project.self, from: data)
            projects.append(project)
        }
        return projects.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func save(_ project: Project) throws {
        try prepare()
        let url = fileURL(for: project.id)
        let data = try ProjectCoding.encoder.encode(project)
        try data.write(to: url, options: .atomic)
        lastError = nil
    }

    func delete(_ id: UUID) throws {
        let url = fileURL(for: id)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        lastError = nil
    }

    func export(_ project: Project, to url: URL) throws {
        let data = try ProjectCoding.encoder.encode(project)
        try data.write(to: url, options: .atomic)
    }

    func importProject(from url: URL) throws -> Project {
        let data = try Data(contentsOf: url)
        let validated = try ProjectImport.validate(data)
        let restored = ProjectImport.restored(validated)
        try save(restored)
        return restored
    }

    func fileURL(for id: UUID) -> URL {
        directory.appendingPathComponent("\(id.uuidString).json")
    }

    func isEmpty() throws -> Bool {
        try prepare()
        let urls = try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        return urls.filter { $0.pathExtension.lowercased() == "json" }.isEmpty
    }
}
