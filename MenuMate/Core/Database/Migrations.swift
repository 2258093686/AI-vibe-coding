import Foundation
import GRDB

/// 数据库迁移：v1 schema 创建 4 张表。
public enum Migrations {
    public static func registerMigrator() -> DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1_initial") { db in
            try db.create(table: "clipboard_items") { t in
                t.column("id", .text).primaryKey()
                t.column("type", .text).notNull()
                t.column("preview_text", .text)
                t.column("full_text", .text)
                t.column("rich_data_path", .text)
                t.column("image_path", .text)
                t.column("thumbnail_blob", .blob)
                t.column("file_name", .text)
                t.column("file_path", .text)
                t.column("source_bundle_id", .text)
                t.column("source_app_name", .text)
                t.column("byte_size", .integer).notNull().defaults(to: 0)
                t.column("copy_count", .integer).notNull().defaults(to: 1)
                t.column("is_pinned", .boolean).notNull().defaults(to: false)
                t.column("created_at", .datetime).notNull()
                t.column("last_copied_at", .datetime).notNull()
            }
            try db.create(indexOn: "clipboard_items", columns: ["last_copied_at"])
            try db.create(indexOn: "clipboard_items", columns: ["type"])
            try db.create(indexOn: "clipboard_items", columns: ["is_pinned"])

            try db.create(table: "traffic_minutes") { t in
                t.column("ts_minute", .integer).primaryKey()
                t.column("rx_bytes", .integer).notNull().defaults(to: 0)
                t.column("tx_bytes", .integer).notNull().defaults(to: 0)
            }

            try db.create(table: "app_blacklist") { t in
                t.column("bundle_id", .text).primaryKey()
                t.column("added_at", .datetime).notNull()
            }

            try db.create(table: "settings") { t in
                t.column("key", .text).primaryKey()
                t.column("value", .text)
            }
        }

        return migrator
    }
}
