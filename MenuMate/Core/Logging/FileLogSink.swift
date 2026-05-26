import Foundation
import os

/// 简易文件日志：把关键事件追加到 ~/Library/Logs/MenuMate/menumate.log。
/// 启动时若文件 > 5MB 或跨天则轮转。
public final class FileLogSink: @unchecked Sendable {
    public static let shared = FileLogSink()

    private let queue = DispatchQueue(label: "io.github.MenuMate.FileLogSink")
    private var handle: FileHandle?
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return f
    }()

    private init() {}

    public func start() {
        queue.sync {
            do {
                try AppPaths.ensureDirectoriesExist()
                rotateIfNeededLocked()
                let fm = FileManager.default
                if !fm.fileExists(atPath: AppPaths.logFile.path) {
                    fm.createFile(atPath: AppPaths.logFile.path, contents: nil)
                }
                handle = try FileHandle(forWritingTo: AppPaths.logFile)
                try? handle?.seekToEnd()
                writeLineLocked("==== MenuMate session start ====")
            } catch {
                Logger.app.error("FileLogSink start failed: \(String(describing: error))")
            }
        }
    }

    public func log(_ category: String, _ level: String, _ message: String) {
        queue.async { [weak self] in
            guard let self else { return }
            let line = "[\(self.dateFormatter.string(from: Date()))] [\(level)] [\(category)] \(message)"
            self.writeLineLocked(line)
        }
    }

    public func flush() {
        queue.sync {
            try? handle?.synchronize()
        }
    }

    // MARK: - Private

    private func writeLineLocked(_ line: String) {
        guard let handle else { return }
        if let data = (line + "\n").data(using: .utf8) {
            try? handle.write(contentsOf: data)
        }
    }

    private func rotateIfNeededLocked() {
        let fm = FileManager.default
        let path = AppPaths.logFile.path
        guard fm.fileExists(atPath: path) else { return }
        let attrs = (try? fm.attributesOfItem(atPath: path)) ?? [:]
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        let modDate = (attrs[.modificationDate] as? Date) ?? .now
        let calendar = Calendar.current
        let crossedDay = !calendar.isDate(modDate, inSameDayAs: .now)
        let tooBig = size > 5 * 1024 * 1024

        guard crossedDay || tooBig else { return }

        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd-HHmmss"
        let archive = AppPaths.logDirectory.appendingPathComponent("menumate.\(fmt.string(from: modDate)).log")
        try? fm.moveItem(at: AppPaths.logFile, to: archive)
    }
}
