import Foundation
import GRDB

public struct TrafficRepository: Sendable {
    private let db: any DatabaseWriter

    public init(db: any DatabaseWriter) {
        self.db = db
    }

    public func appendMinute(tsMinute: Int64, rxDelta: Int64, txDelta: Int64) throws {
        let rxSafe = max(0, rxDelta)
        let txSafe = max(0, txDelta)
        try db.write { conn in
            try conn.execute(
                sql: """
                INSERT INTO traffic_minutes (ts_minute, rx_bytes, tx_bytes)
                VALUES (?, ?, ?)
                ON CONFLICT(ts_minute) DO UPDATE SET
                    rx_bytes = rx_bytes + excluded.rx_bytes,
                    tx_bytes = tx_bytes + excluded.tx_bytes
                """,
                arguments: [tsMinute, rxSafe, txSafe]
            )
        }
    }

    public func todayTotals(now: Date = .now, timeZone: TimeZone = .current) throws -> (rx: Int64, tx: Int64) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let startOfDay = calendar.startOfDay(for: now)
        let startMin = Int64(startOfDay.timeIntervalSince1970 / 60)
        return try sum(fromMinute: startMin)
    }

    public func last30DaysTotals(now: Date = .now) throws -> (rx: Int64, tx: Int64) {
        let cutoff = now.addingTimeInterval(-30 * 86_400)
        let startMin = Int64(cutoff.timeIntervalSince1970 / 60)
        return try sum(fromMinute: startMin)
    }

    public func purgeOlderThan(days: Int) throws {
        let cutoff = Date().addingTimeInterval(-Double(days) * 86_400)
        let cutoffMin = Int64(cutoff.timeIntervalSince1970 / 60)
        _ = try db.write { conn in
            try conn.execute(sql: "DELETE FROM traffic_minutes WHERE ts_minute < ?", arguments: [cutoffMin])
        }
    }

    private func sum(fromMinute: Int64) throws -> (rx: Int64, tx: Int64) {
        try db.read { conn in
            let row = try Row.fetchOne(
                conn,
                sql: "SELECT IFNULL(SUM(rx_bytes), 0) AS rx, IFNULL(SUM(tx_bytes), 0) AS tx FROM traffic_minutes WHERE ts_minute >= ?",
                arguments: [fromMinute]
            )
            let rx: Int64 = row?["rx"] ?? 0
            let tx: Int64 = row?["tx"] ?? 0
            return (rx, tx)
        }
    }
}
