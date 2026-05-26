import Foundation
import GRDB

public enum ClipboardItemType: String, Codable, CaseIterable, DatabaseValueConvertible, Sendable {
    case text       = "text"
    case image      = "image"
    case file       = "file"
    case richText   = "rich_text"
}

public struct ClipboardItem: Codable, Identifiable, Hashable, Sendable, FetchableRecord, PersistableRecord {

    public static let databaseTableName = "clipboard_items"

    public var id: String
    public var type: ClipboardItemType
    public var previewText: String?
    public var fullText: String?
    public var richDataPath: String?
    public var imagePath: String?
    public var thumbnailBlob: Data?
    public var fileName: String?
    public var filePath: String?
    public var sourceBundleId: String?
    public var sourceAppName: String?
    public var byteSize: Int64
    public var copyCount: Int
    public var isPinned: Bool
    public var createdAt: Date
    public var lastCopiedAt: Date

    public init(id: String = UUID().uuidString,
                type: ClipboardItemType,
                previewText: String? = nil,
                fullText: String? = nil,
                richDataPath: String? = nil,
                imagePath: String? = nil,
                thumbnailBlob: Data? = nil,
                fileName: String? = nil,
                filePath: String? = nil,
                sourceBundleId: String? = nil,
                sourceAppName: String? = nil,
                byteSize: Int64 = 0,
                copyCount: Int = 1,
                isPinned: Bool = false,
                createdAt: Date = .now,
                lastCopiedAt: Date = .now) {
        self.id = id
        self.type = type
        self.previewText = previewText
        self.fullText = fullText
        self.richDataPath = richDataPath
        self.imagePath = imagePath
        self.thumbnailBlob = thumbnailBlob
        self.fileName = fileName
        self.filePath = filePath
        self.sourceBundleId = sourceBundleId
        self.sourceAppName = sourceAppName
        self.byteSize = byteSize
        self.copyCount = copyCount
        self.isPinned = isPinned
        self.createdAt = createdAt
        self.lastCopiedAt = lastCopiedAt
    }

    public enum Columns {
        public static let id = Column("id")
        public static let type = Column("type")
        public static let previewText = Column("preview_text")
        public static let fullText = Column("full_text")
        public static let richDataPath = Column("rich_data_path")
        public static let imagePath = Column("image_path")
        public static let thumbnailBlob = Column("thumbnail_blob")
        public static let fileName = Column("file_name")
        public static let filePath = Column("file_path")
        public static let sourceBundleId = Column("source_bundle_id")
        public static let sourceAppName = Column("source_app_name")
        public static let byteSize = Column("byte_size")
        public static let copyCount = Column("copy_count")
        public static let isPinned = Column("is_pinned")
        public static let createdAt = Column("created_at")
        public static let lastCopiedAt = Column("last_copied_at")
    }

    public enum CodingKeys: String, CodingKey {
        case id, type
        case previewText = "preview_text"
        case fullText = "full_text"
        case richDataPath = "rich_data_path"
        case imagePath = "image_path"
        case thumbnailBlob = "thumbnail_blob"
        case fileName = "file_name"
        case filePath = "file_path"
        case sourceBundleId = "source_bundle_id"
        case sourceAppName = "source_app_name"
        case byteSize = "byte_size"
        case copyCount = "copy_count"
        case isPinned = "is_pinned"
        case createdAt = "created_at"
        case lastCopiedAt = "last_copied_at"
    }
}
