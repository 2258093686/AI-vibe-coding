import Foundation
import GRDB

public struct ClipboardRepository: Sendable {
    private let db: any DatabaseWriter

    public init(db: any DatabaseWriter) {
        self.db = db
    }

    public func insert(_ item: ClipboardItem) throws {
        try db.write { conn in
            try item.insert(conn)
        }
    }

    public func updateLastCopied(id: String, at: Date) throws {
        try db.write { conn in
            try conn.execute(
                sql: """
                UPDATE clipboard_items SET last_copied_at = ?, copy_count = copy_count + 1
                WHERE id = ?
                """,
                arguments: [at, id]
            )
        }
    }

    public func togglePin(id: String) throws {
        try db.write { conn in
            try conn.execute(
                sql: "UPDATE clipboard_items SET is_pinned = NOT is_pinned WHERE id = ?",
                arguments: [id]
            )
        }
    }

    @discardableResult
    public func delete(id: String) throws -> ClipboardItem? {
        try db.write { conn in
            let item = try ClipboardItem.filter(ClipboardItem.Columns.id == id).fetchOne(conn)
            _ = try ClipboardItem.deleteOne(conn, key: id)
            return item
        }
    }

    public func deleteAll() throws -> [ClipboardItem] {
        try db.write { conn in
            let items = try ClipboardItem.fetchAll(conn)
            _ = try ClipboardItem.deleteAll(conn)
            return items
        }
    }

    public func fetchAll(limit: Int? = nil) throws -> [ClipboardItem] {
        try db.read { conn in
            var query = ClipboardItem
                .order(ClipboardItem.Columns.isPinned.desc, ClipboardItem.Columns.lastCopiedAt.desc)
            if let limit {
                query = query.limit(limit)
            }
            return try query.fetchAll(conn)
        }
    }

    public func search(query: String, type: ClipboardItemType?) throws -> [ClipboardItem] {
        try db.read { conn in
            var request: QueryInterfaceRequest<ClipboardItem> = ClipboardItem.all()
            let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if !q.isEmpty {
                let pattern = "%\(q)%"
                request = request.filter(
                    ClipboardItem.Columns.previewText.like(pattern) ||
                    ClipboardItem.Columns.fullText.like(pattern) ||
                    ClipboardItem.Columns.fileName.like(pattern)
                )
            }
            if let t = type {
                request = request.filter(ClipboardItem.Columns.type == t.rawValue)
            }
            request = request.order(
                ClipboardItem.Columns.isPinned.desc,
                ClipboardItem.Columns.lastCopiedAt.desc
            )
            return try request.fetchAll(conn)
        }
    }

    public func latestNonPinned() throws -> ClipboardItem? {
        try db.read { conn in
            try ClipboardItem
                .filter(ClipboardItem.Columns.isPinned == false)
                .order(ClipboardItem.Columns.lastCopiedAt.desc)
                .fetchOne(conn)
        }
    }

    public func enforceCapacity(max: Int) throws -> [ClipboardItem] {
        try db.write { conn in
            let countAll = try ClipboardItem.fetchCount(conn)
            if countAll <= max { return [] }
            let toRemove = countAll - max
            let victims = try ClipboardItem
                .filter(ClipboardItem.Columns.isPinned == false)
                .order(ClipboardItem.Columns.lastCopiedAt.asc)
                .limit(toRemove)
                .fetchAll(conn)
            for v in victims {
                _ = try ClipboardItem.deleteOne(conn, key: v.id)
            }
            return victims
        }
    }
}
