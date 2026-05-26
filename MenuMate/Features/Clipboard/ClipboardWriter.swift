import AppKit

public enum ClipboardWriter {
    @MainActor
    public static func write(_ item: ClipboardItem) throws {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.type {
        case .text, .richText:
            if let s = item.fullText {
                pb.setString(s, forType: .string)
            }
        case .image:
            if let rel = item.imagePath {
                let url = AppPaths.imagesDirectory.appendingPathComponent(rel)
                if let data = try? Data(contentsOf: url) {
                    pb.setData(data, forType: .png)
                }
            } else if let blob = item.thumbnailBlob {
                pb.setData(blob, forType: .png)
            }
        case .file:
            if let p = item.filePath {
                let url = URL(fileURLWithPath: p)
                pb.writeObjects([url as NSURL])
            }
        }
    }
}
