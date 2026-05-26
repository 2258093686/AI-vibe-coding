import Foundation

public enum ClipboardExporter {
    public struct ExportResult: Sendable {
        public let jsonURL: URL
        public let imagesDirectory: URL
    }

    public static func export(items: [ClipboardItem], to directory: URL) throws -> ExportResult {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let imagesDir = directory.appendingPathComponent("images", isDirectory: true)
        try fm.createDirectory(at: imagesDir, withIntermediateDirectories: true)

        // 拷贝图片
        for item in items where item.type == .image {
            if let rel = item.imagePath {
                let src = AppPaths.imagesDirectory.appendingPathComponent(rel)
                if fm.fileExists(atPath: src.path) {
                    let dst = imagesDir.appendingPathComponent(rel)
                    try? fm.removeItem(at: dst)
                    try? fm.copyItem(at: src, to: dst)
                }
            }
        }

        // 写 JSON（不导出 BLOB；保留 imagePath 引用）
        var exportItems = items
        for i in exportItems.indices {
            exportItems[i].thumbnailBlob = nil
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(exportItems)
        let jsonURL = directory.appendingPathComponent("clipboard.json")
        try data.write(to: jsonURL, options: .atomic)
        return ExportResult(jsonURL: jsonURL, imagesDirectory: imagesDir)
    }
}
