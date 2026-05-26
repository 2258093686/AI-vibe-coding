import Foundation
import Defaults

public enum InterfaceStrategy: String, Codable, Defaults.Serializable, CaseIterable, Sendable {
    case defaultRoute   // 默认路由跟随
    case sumAllPhysical // 所有物理接口求和
    case manual         // 手动选择
}

public enum UnitSystem: String, Codable, Defaults.Serializable, CaseIterable, Sendable {
    case autoBytes      // 自动跳档 B/KB/MB/GB
    case mbps           // Mbps（按位）
}

public enum MenuBarMode: String, Codable, Defaults.Serializable, CaseIterable, Sendable {
    case combined       // 整合（v1.0 唯一可用）
}

public enum SamplingInterval: Int, Codable, Defaults.Serializable, CaseIterable, Sendable {
    case one = 1
    case two = 2
    case five = 5
}

extension Defaults.Keys {
    // 通用
    public static let launchAtLogin             = Key<Bool>("launchAtLogin", default: false)
    public static let menuBarMode               = Key<MenuBarMode>("menuBarMode", default: .combined)

    // 剪贴板
    public static let clipboardPersistEnabled   = Key<Bool>("clipboardPersistEnabled", default: true)
    public static let clipboardMaxItems         = Key<Int>("clipboardMaxItems", default: 500)
    public static let clipboardMaxItemBytes     = Key<Int>("clipboardMaxItemBytes", default: 10 * 1024 * 1024)
    public static let ignoreConcealedType       = Key<Bool>("ignoreConcealedType", default: true)

    // 网速
    public static let samplingInterval          = Key<SamplingInterval>("samplingInterval", default: .one)
    public static let emaEnabled                = Key<Bool>("emaEnabled", default: true)
    public static let unitSystem                = Key<UnitSystem>("unitSystem", default: .autoBytes)
    public static let interfaceStrategy         = Key<InterfaceStrategy>("interfaceStrategy", default: .defaultRoute)
    public static let manualInterfaces          = Key<[String]>("manualInterfaces", default: [])
    public static let includeVPNTraffic         = Key<Bool>("includeVPNTraffic", default: true)
    public static let lowPowerMode              = Key<Bool>("lowPowerMode", default: false)

    // 首启
    public static let didShowWelcome            = Key<Bool>("didShowWelcome", default: false)

    // 更新
    public static let lastUpdateCheckAt         = Key<Date?>("lastUpdateCheckAt", default: nil)
    public static let dismissedUpdateTag        = Key<String?>("dismissedUpdateTag", default: nil)
}
