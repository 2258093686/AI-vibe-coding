import AppKit
@preconcurrency import Combine
import Defaults
import Foundation
import GRDB
import os

public actor ClipboardService {
    public static let shared = ClipboardService()

    private var timer: Task<Void, Never>?
    private var lastChangeCount: Int = NSPasteboard.general.changeCount
    private lazy var repo = ClipboardRepository(db: AppDatabase.shared.writer)
    private let imageStore = ImageStore()
    nonisolated(unsafe) private let itemsSubject = CurrentValueSubject<[ClipboardItem], Never>([])
    private let pollInterval: UInt64 = 500_000_000 // 0.5s

    nonisolated public var itemsPublisher: AnyPublisher<[ClipboardItem], Never> {
        itemsSubject.eraseToAnyPublisher()
    }

    public func start() async {
        guard timer == nil else { return }
        Logger.clipboard.info("ClipboardService starting")
        await reloadItems()
        timer = Task { [weak self] in
            while !Task.isCancelled {
                await self?.sampleOnce()
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
        }
    }

    public func stop() async {
        timer?.cancel()
        timer = nil
    }

    public func sampleOnce() async {
        let pb = NSPasteboard.general
        let cc = pb.changeCount
        if cc == lastChangeCount { return }
        lastChangeCount = cc

        if !Defaults[.clipboardPersistEnabled] { return }

        guard let candidate = await buildCandidate() else { return }

        let blacklist = (try? await fetchBlacklist()) ?? []
        let context = ClipboardFilterContext(
            maxBytes: Defaults[.clipboardMaxItemBytes],
            ignoreConcealed: Defaults[.ignoreConcealedType],
            blacklistBundleIds: Set(blacklist)
        )
        let hasConcealed = pb.types?.contains(.concealed) ?? false
        let latest = try? repo.latestNonPinned()
        let decision = ClipboardFilter.decide(
            candidate: candidate,
            latest: latest,
            hasConcealedFlag: hasConcealed,
            context: context
        )

        switch decision {
        case .accept:
            do {
                try repo.insert(candidate)
                let victims = (try? repo.enforceCapacity(max: Defaults[.clipboardMaxItems])) ?? []
                for v in victims {
                    if let p = v.imagePath { try? imageStore.deleteOriginal(relativePath: p) }
                }
                await reloadItems()
            } catch {
                Logger.clipboard.error("insert failed: \(String(describing: error))")
            }
        case .mergeWithLatest:
            if let latestId = latest?.id {
                try? repo.updateLastCopied(id: latestId, at: .now)
                await reloadItems()
            }
        case .rejectTooLarge, .rejectConcealed, .rejectBlacklisted:
            Logger.clipboard.debug("rejected: \(String(describing: decision))")
        }
    }

    public func togglePin(itemId: String) async throws {
        try repo.togglePin(id: itemId)
        await reloadItems()
    }

    public func delete(itemId: String) async throws {
        if let removed = try repo.delete(id: itemId), let p = removed.imagePath {
            try? imageStore.deleteOriginal(relativePath: p)
        }
        await reloadItems()
    }

    public func clearAll() async throws {
        let removed = try repo.deleteAll()
        for r in removed {
            if let p = r.imagePath { try? imageStore.deleteOriginal(relativePath: p) }
        }
        await reloadItems()
    }

    @MainActor
    public func writeBack(itemId: String) async throws {
        // 写回需要主线程；先取到 item
        let item = try await fetchItem(itemId: itemId)
        guard let item else { return }
        try ClipboardWriter.write(item)
        // 防止刚写回又被当作新入库
        await self.markWriteBack()
    }

    public func fetchItem(itemId: String) async throws -> ClipboardItem? {
        try await AppDatabase.shared.writer.read { conn in
            try ClipboardItem.filter(ClipboardItem.Columns.id == itemId).fetchOne(conn)
        }
    }

    public func snapshot() async -> [ClipboardItem] {
        itemsSubject.value
    }

    public func search(query: String, type: ClipboardItemType?) async -> [ClipboardItem] {
        (try? repo.search(query: query, type: type)) ?? []
    }

    // MARK: - Private

    private func markWriteBack() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    private func reloadItems() async {
        let items = (try? repo.fetchAll(limit: 500)) ?? []
        itemsSubject.send(items)
    }

    @MainActor
    private func buildCandidate() async -> ClipboardItem? {
        let pb = NSPasteboard.general
        let frontApp = NSWorkspace.shared.frontmostApplication
        let bundle = frontApp?.bundleIdentifier
        let appName = frontApp?.localizedName

        // 文件 URL
        if let urls = pb.readObjects(forClasses: [NSURL.self],
                                     options: [.urlReadingFileURLsOnly: true]) as? [URL],
           let first = urls.first {
            let attrs = try? FileManager.default.attributesOfItem(atPath: first.path)
            let size = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
            return ClipboardItem(
                type: .file,
                previewText: first.lastPathComponent,
                fileName: first.lastPathComponent,
                filePath: first.path,
                sourceBundleId: bundle,
                sourceAppName: appName,
                byteSize: size
            )
        }

        // 图片
        if let data = pb.data(forType: .png) ?? pb.data(forType: .tiff) {
            let id = UUID().uuidString
            let imageStore = ImageStore()
            do {
                let rel = try imageStore.writeOriginal(data, id: id)
                let thumb = try imageStore.makeThumbnail(from: data)
                return ClipboardItem(
                    id: id,
                    type: .image,
                    previewText: "[图片]",
                    imagePath: rel,
                    thumbnailBlob: thumb,
                    sourceBundleId: bundle,
                    sourceAppName: appName,
                    byteSize: Int64(data.count)
                )
            } catch {
                Logger.clipboard.error("image build failed: \(String(describing: error))")
                return nil
            }
        }

        // 富文本
        let hasRTF = (pb.data(forType: .rtf) != nil) || (pb.data(forType: .html) != nil)
        if let s = pb.string(forType: .string) {
            let preview = String(s.prefix(500))
            return ClipboardItem(
                type: hasRTF ? .richText : .text,
                previewText: preview,
                fullText: s,
                sourceBundleId: bundle,
                sourceAppName: appName,
                byteSize: Int64(s.utf8.count)
            )
        }

        return nil
    }

    private func fetchBlacklist() async throws -> [String] {
        try await AppDatabase.shared.writer.read { conn in
            try String.fetchAll(conn, sql: "SELECT bundle_id FROM app_blacklist")
        }
    }
}
