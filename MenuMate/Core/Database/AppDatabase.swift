import Foundation
import GRDB

/// GRDB DatabaseQueue 包装。启动时执行 migration。
public final class AppDatabase: @unchecked Sendable {
    public static let shared: AppDatabase = {
        do {
            try AppPaths.ensureDirectoriesExist()
            return try AppDatabase(path: AppPaths.databaseFile)
        } catch {
            fatalError("AppDatabase init failed: \(error)")
        }
    }()

    public let writer: any DatabaseWriter

    public init(path: URL) throws {
        let queue = try DatabaseQueue(path: path.path)
        self.writer = queue
        try migrate()
    }

    public func migrate() throws {
        try Migrations.registerMigrator().migrate(writer)
    }
}
