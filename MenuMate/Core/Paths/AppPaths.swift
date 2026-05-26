import Foundation

public enum AppPaths {
    /// ~/Library/Application Support/MenuMate
    public static let supportDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("MenuMate", isDirectory: true)
    }()

    /// ~/Library/Application Support/MenuMate/menumate.db
    public static let databaseFile: URL = supportDirectory.appendingPathComponent("menumate.db")

    /// ~/Library/Application Support/MenuMate/images/
    public static let imagesDirectory: URL = supportDirectory.appendingPathComponent("images", isDirectory: true)

    /// ~/Library/Logs/MenuMate/menumate.log
    public static let logFile: URL = {
        let base = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Logs/MenuMate/menumate.log")
    }()

    /// ~/Library/Logs/MenuMate/
    public static let logDirectory: URL = logFile.deletingLastPathComponent()

    /// ~/Library/Application Support/MenuMate/exports/
    public static let exportsDirectory: URL = supportDirectory.appendingPathComponent("exports", isDirectory: true)

    public static let defaultsSuiteName: String? = nil

    /// 启动时确保所有目录存在。
    public static func ensureDirectoriesExist() throws {
        let fm = FileManager.default
        for dir in [supportDirectory, imagesDirectory, logDirectory, exportsDirectory] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }
}
