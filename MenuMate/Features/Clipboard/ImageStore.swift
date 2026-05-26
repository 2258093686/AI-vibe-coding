import Foundation
import AppKit
import UniformTypeIdentifiers

public struct ImageStore: Sendable {
    public let rootDirectory: URL

    public init(rootDirectory: URL = AppPaths.imagesDirectory) {
        self.rootDirectory = rootDirectory
    }

    /// 写入原图 PNG；返回相对文件名（如 "A1B2.png"）。
    public func writeOriginal(_ data: Data, id: String) throws -> String {
        try FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        let pngData = try ensurePNG(data)
        let name = "\(id).png"
        let url = rootDirectory.appendingPathComponent(name)
        try pngData.write(to: url, options: .atomic)
        return name
    }

    /// 生成 256 px 最长边 JPEG 缩略图（≤200KB），返回 Data。
    public func makeThumbnail(from imageData: Data) throws -> Data {
        guard let nsImg = NSImage(data: imageData) else {
            throw NSError(domain: "ImageStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "invalid image data"])
        }
        let target: CGFloat = 256
        let size = nsImg.size
        let maxSide = max(size.width, size.height)
        let scale = maxSide > target ? target / maxSide : 1.0
        let newSize = NSSize(width: floor(size.width * scale), height: floor(size.height * scale))

        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(newSize.width),
            pixelsHigh: Int(newSize.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let bitmap = rep else {
            throw NSError(domain: "ImageStore", code: 2)
        }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        nsImg.draw(in: NSRect(origin: .zero, size: newSize),
                   from: NSRect(origin: .zero, size: size),
                   operation: .copy,
                   fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        var quality: CGFloat = 0.85
        while quality > 0.3 {
            if let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: quality]) {
                if jpeg.count <= 200 * 1024 {
                    return jpeg
                }
            }
            quality -= 0.1
        }
        return bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.3]) ?? Data()
    }

    public func deleteOriginal(relativePath: String) throws {
        let url = rootDirectory.appendingPathComponent(relativePath)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    public func totalBytesOnDisk() throws -> Int64 {
        var total: Int64 = 0
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: rootDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        for url in items {
            let attrs = try fm.attributesOfItem(atPath: url.path)
            if let size = attrs[.size] as? NSNumber {
                total += size.int64Value
            }
        }
        return total
    }

    private func ensurePNG(_ data: Data) throws -> Data {
        // 已是 PNG 直接返回
        if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
            return data
        }
        guard let img = NSImage(data: data),
              let tiff = img.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "ImageStore", code: 3, userInfo: [NSLocalizedDescriptionKey: "cannot convert to PNG"])
        }
        return png
    }
}
