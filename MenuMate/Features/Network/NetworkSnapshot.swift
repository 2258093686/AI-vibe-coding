import Foundation

/// 单次采样后发布给 UI 的实时快照。不入库。
public struct NetworkSnapshot: Equatable, Sendable {
    public var uploadBytesPerSec: Double
    public var downloadBytesPerSec: Double
    public var rawUploadBytesPerSec: Double
    public var rawDownloadBytesPerSec: Double
    public var activeInterface: String?
    public var timestamp: Date

    public init(uploadBytesPerSec: Double = 0,
                downloadBytesPerSec: Double = 0,
                rawUploadBytesPerSec: Double = 0,
                rawDownloadBytesPerSec: Double = 0,
                activeInterface: String? = nil,
                timestamp: Date = .now) {
        self.uploadBytesPerSec = uploadBytesPerSec
        self.downloadBytesPerSec = downloadBytesPerSec
        self.rawUploadBytesPerSec = rawUploadBytesPerSec
        self.rawDownloadBytesPerSec = rawDownloadBytesPerSec
        self.activeInterface = activeInterface
        self.timestamp = timestamp
    }
}

public struct TrafficTotals: Equatable, Sendable {
    public var todayUploadBytes: Int64
    public var todayDownloadBytes: Int64
    public var monthUploadBytes: Int64
    public var monthDownloadBytes: Int64

    public init(todayUploadBytes: Int64 = 0,
                todayDownloadBytes: Int64 = 0,
                monthUploadBytes: Int64 = 0,
                monthDownloadBytes: Int64 = 0) {
        self.todayUploadBytes = todayUploadBytes
        self.todayDownloadBytes = todayDownloadBytes
        self.monthUploadBytes = monthUploadBytes
        self.monthDownloadBytes = monthDownloadBytes
    }
}

public struct NetworkInfo: Equatable, Sendable {
    public var publicIP: String?
    public var localIPv4: String?
    public var gatewayIP: String?

    public init(publicIP: String? = nil, localIPv4: String? = nil, gatewayIP: String? = nil) {
        self.publicIP = publicIP
        self.localIPv4 = localIPv4
        self.gatewayIP = gatewayIP
    }
}
