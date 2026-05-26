import Foundation

public struct ClipboardFilterContext: Sendable {
    public let maxBytes: Int
    public let ignoreConcealed: Bool
    public let blacklistBundleIds: Set<String>

    public init(maxBytes: Int, ignoreConcealed: Bool, blacklistBundleIds: Set<String>) {
        self.maxBytes = maxBytes
        self.ignoreConcealed = ignoreConcealed
        self.blacklistBundleIds = blacklistBundleIds
    }
}

public enum ClipboardFilterDecision: Equatable, Sendable {
    case accept
    case mergeWithLatest
    case rejectTooLarge
    case rejectConcealed
    case rejectBlacklisted
}

public enum ClipboardFilter {

    public static func decide(
        candidate: ClipboardItem,
        latest: ClipboardItem?,
        hasConcealedFlag: Bool,
        context: ClipboardFilterContext
    ) -> ClipboardFilterDecision {

        // 1. 黑名单
        if let bundle = candidate.sourceBundleId, context.blacklistBundleIds.contains(bundle) {
            return .rejectBlacklisted
        }

        // 2. 敏感标记
        if context.ignoreConcealed && hasConcealedFlag {
            return .rejectConcealed
        }

        // 3. 大小
        if candidate.byteSize > Int64(context.maxBytes) {
            return .rejectTooLarge
        }

        // 4. 去重：与"最新一条非置顶"内容相同
        if let latest, isSameContent(latest, candidate) {
            return .mergeWithLatest
        }

        return .accept
    }

    private static func isSameContent(_ a: ClipboardItem, _ b: ClipboardItem) -> Bool {
        guard a.type == b.type else { return false }
        switch a.type {
        case .text, .richText:
            return a.fullText == b.fullText
        case .file:
            return a.filePath == b.filePath
        case .image:
            return a.byteSize == b.byteSize && a.thumbnailBlob?.count == b.thumbnailBlob?.count
        }
    }
}
