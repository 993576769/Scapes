import AppKit

enum Wallpaper {
    static func save(_ data: Data, name: String, in folder: URL) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var url = folder.appending(path: name)
        if FileManager.default.fileExists(atPath: url.path) {
            url = folder.appending(path: "Scapes-\(UUID().uuidString).jpg")
        }
        try data.write(to: url, options: .withoutOverwriting)
        return url
    }

    @MainActor static func apply(_ data: Data, name: String) throws {
        guard let screen = NSScreen.main else { throw Failure("没有可用的显示器。") }
        let folder = URL.applicationSupportDirectory.appending(path: "Scapes/Wallpapers")
        let url = try save(data, name: name, in: folder)
        let workspace = NSWorkspace.shared
        do {
            try workspace.setDesktopImageURL(url, for: screen)
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
        // Keep the latest ten files and anything still in use on a connected screen.
        let active = Set(NSScreen.screens.compactMap { workspace.desktopImageURL(for: $0)?.standardizedFileURL })
        let files = (try? FileManager.default.contentsOfDirectory(at: folder,
            includingPropertiesForKeys: [.creationDateKey])) ?? []
        func created(_ file: URL) -> Date {
            (try? file.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
        }
        let photos = files.filter { $0.lastPathComponent.hasPrefix("Scapes-") && $0.pathExtension == "jpg" }
        for file in photos.sorted(by: { created($0) > created($1) }).dropFirst(10)
            where file != url && !active.contains(file.standardizedFileURL) {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
