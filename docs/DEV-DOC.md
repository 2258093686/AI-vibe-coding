# MenuMate · 开发实施文档（DEV-DOC v1.0）

| 字段 | 值 |
|---|---|
| 对应 PRD | docs/PRD.md v1.0 |
| 对应技术评估 | docs/TECH-DESIGN.md v1.0 |
| 文档版本 | v1.0 |
| 日期 | 2026-05-23 |
| 受众 | 拿到本文档即可动手写代码的 Swift 工程师 / AI 编码助手 |

> 本文档是 PRD + TECH-DESIGN 的工程落地手册。需求层不再回溯，决策层不再讨论，直接给路径、签名、表名、命令。

---

## 0. 阅读指南

- 出现 `~/Library/...` 一律指当前用户主目录下的真实路径，不要替换。
- 所有 Swift 代码块都是**实际要写入工程的代码骨架**（含完整 import、类型、签名、可空性、并发标注），可直接复制后补全方法体。
- "P0 / P1 / P2" 在第 9 章定义。
- "必须 / 应当 / 可以" 严格按 RFC 2119 解读。
- 仓库根目录 = `/Users/bpbl/文档/code/AI/AI-vibe-coding/`（开发期），发布仓库 = `https://github.com/2258093686/AI-vibe-coding`。

---

## 1. 项目目录结构

> 以仓库根为基准。Xcode 工程文件 `MenuMate.xcodeproj` 与源代码文件夹 `MenuMate/` 平级。

```
AI-vibe-coding/
├── README.md                          # 用户安装 + Gatekeeper 绕过 + 截图
├── LICENSE                            # MIT
├── .gitignore                         # 含 .build/ DerivedData/ *.xcuserdata
├── .swiftlint.yml                     # SwiftLint 规则
├── .swiftformat                       # swiftformat 规则
├── docs/
│   ├── PRD.md
│   ├── TECH-DESIGN.md
│   ├── DEV-DOC.md                     # 本文档
│   └── 需求澄清-提示词与问答.md
├── .github/
│   └── workflows/
│       ├── ci.yml                     # PR 触发：build + test + lint
│       └── release.yml                # tag 触发：archive + DMG + gh release
├── scripts/
│   ├── create-dmg.sh                  # 调用 create-dmg 打包
│   └── bump-version.sh                # 改 Info.plist 版本号
├── MenuMate.xcodeproj/                # Xcode 工程
└── MenuMate/                          # 主 target 源码
    ├── Info.plist                     # LSUIElement=false, NSHumanReadableCopyright 等
    ├── MenuMate.entitlements          # 空文件（沙盒关闭、无特权）
    ├── App/
    │   ├── MenuMateApp.swift          # @main, Scene = MenuBarExtra + Settings
    │   └── AppDelegate.swift          # NSApplicationDelegate, SMAppService 注册, 启动/退出钩子
    ├── Features/
    │   ├── Clipboard/
    │   │   ├── ClipboardService.swift         # actor, NSPasteboard 0.5s 轮询
    │   │   ├── ClipboardItem.swift            # 数据模型 + GRDB Codable
    │   │   ├── ClipboardRepository.swift      # GRDB CRUD + 淘汰逻辑
    │   │   ├── ClipboardFilter.swift          # 大小/敏感/黑名单/去重 决策器
    │   │   ├── ClipboardWriter.swift          # 写回 NSPasteboard
    │   │   ├── ImageStore.swift               # 原图落盘 + 缩略图生成
    │   │   ├── ClipboardExporter.swift        # 导出 JSON + 图片子目录
    │   │   └── Views/
    │   │       ├── ClipboardListView.swift
    │   │       ├── ClipboardItemRow.swift
    │   │       ├── ClipboardPreviewPane.swift
    │   │       ├── ClipboardSearchPanel.swift # ⌘⌥V 独立 NSPanel 的 SwiftUI 内容
    │   │       └── ClipboardEmptyStateView.swift
    │   ├── Network/
    │   │   ├── NetworkMonitorService.swift    # actor, 采样定时器 + 默认路由跟随
    │   │   ├── InterfaceEnumerator.swift      # getifaddrs / sysctl 封装
    │   │   ├── TrafficCounter.swift           # if_data64 字节读取
    │   │   ├── TrafficRepository.swift        # traffic_minutes 表读写 + 聚合
    │   │   ├── EMASmoother.swift              # α=0.3 指数平滑
    │   │   ├── PublicIPFetcher.swift          # 三源回退
    │   │   ├── LocalNetInfo.swift             # 本地 IP / 网关 IP
    │   │   ├── NetworkSnapshot.swift          # 实时快照模型
    │   │   └── Views/
    │   │       ├── NetworkDetailView.swift
    │   │       ├── MenuBarSpeedLabel.swift    # NSAttributedString 双行渲染
    │   │       ├── SpeedChart.swift           # Swift Charts
    │   │       └── NetworkInfoBlock.swift
    │   ├── MenuBar/
    │   │   ├── MenuBarRootView.swift          # MenuBarExtra 的 content：网速详情 + 剪贴板
    │   │   └── UpdateBanner.swift             # 自更新横幅
    │   ├── Settings/
    │   │   ├── SettingsView.swift             # TabView 容器
    │   │   ├── GeneralTab.swift
    │   │   ├── ClipboardTab.swift
    │   │   ├── NetworkTab.swift
    │   │   ├── AboutTab.swift
    │   │   └── BlacklistEditor.swift
    │   ├── Updater/
    │   │   └── UpdateChecker.swift            # GitHub Releases API + 横幅状态
    │   └── Onboarding/
    │       └── WelcomeWindow.swift            # 首启单步引导
    ├── Core/
    │   ├── Database/
    │   │   ├── AppDatabase.swift              # GRDB DatabaseQueue 单例
    │   │   └── Migrations.swift               # v1 schema
    │   ├── Hotkey/
    │   │   └── HotkeyManager.swift            # KeyboardShortcuts 封装
    │   ├── Logging/
    │   │   ├── Logger+App.swift               # os.Logger category 定义
    │   │   └── FileLogSink.swift              # 文件落盘 + 轮转
    │   ├── Preferences/
    │   │   ├── Defaults+Keys.swift            # Defaults.Keys 集中定义
    │   │   └── AppSettings.swift              # 包装类型
    │   ├── Paths/
    │   │   └── AppPaths.swift                 # 所有路径常量
    │   ├── Concurrency/
    │   │   └── MainActorBox.swift             # 跨 actor 工具
    │   └── Extensions/
    │       ├── ByteFormatter.swift            # 速率/容量格式化
    │       ├── Date+Relative.swift
    │       └── NSPasteboard+Types.swift
    ├── Resources/
    │   ├── Assets.xcassets
    │   │   ├── AppIcon.appiconset
    │   │   └── MenuBarIcon.imageset           # 模板图标（isTemplate=true）
    │   └── zh-Hans.lproj/
    │       └── Localizable.strings
    └── Supporting/
        └── MenuMate-Bridging-Header.h        # 若用 sysctl C API，可不要
└── MenuMateTests/
    ├── ClipboardFilterTests.swift
    ├── ClipboardRepositoryTests.swift
    ├── EMASmootherTests.swift
    ├── TrafficCounterTests.swift
    ├── DatabaseMigrationTests.swift
    ├── ByteFormatterTests.swift
    └── Fixtures/
        └── sample-pasteboard-payloads.json
```

---

## 2. 技术栈与依赖清单

### 2.1 语言与平台

| 项 | 版本 |
|---|---|
| Swift | 6.0（严格并发：`SWIFT_STRICT_CONCURRENCY = complete`） |
| 最低部署目标 | macOS 26.0 |
| 架构 | arm64 only（`ARCHS = arm64`，`EXCLUDED_ARCHS[sdk=*]= x86_64`） |
| Xcode | 16.0+（用支持 macOS 26 SDK 的版本） |
| SDK | macOS 26 SDK |

### 2.2 第三方依赖（全部 Swift Package Manager 接入，全部 MIT）

| 库 | 仓库 | 版本约束 | 用途 |
|---|---|---|---|
| GRDB.swift | https://github.com/groue/GRDB.swift | `from: 6.29.0` | SQLite ORM + 迁移 + 连接池 |
| KeyboardShortcuts | https://github.com/sindresorhus/KeyboardShortcuts | `from: 2.2.0` | 全局快捷键 + 改键 UI |
| Defaults | https://github.com/sindresorhus/Defaults | `from: 8.2.0` | 类型安全 UserDefaults |

> 不使用 Sparkle、不使用第三方 UI 库、不使用 CocoaPods/Carthage。

### 2.3 系统框架

- `SwiftUI`、`AppKit`、`Combine`
- `Network`（NWPathMonitor）
- `Charts`（Swift Charts）
- `os`（Logger）
- `ServiceManagement`（SMAppService）
- `UniformTypeIdentifiers`
- `Darwin`（getifaddrs / sysctl）

### 2.4 开发期工具

- SwiftLint（pre-commit hook + CI）
- swiftformat（pre-commit hook）
- `create-dmg`（Homebrew：`brew install create-dmg`）
- `gh` CLI（GitHub Actions runner 自带）

---

## 3. 各模块职责拆分

### 3.1 App 入口与菜单栏管理

**职责**：进程生命周期、Scene 装配、菜单栏单 item 渲染、Settings 窗口、Dock 入口。

**关键文件**：
- `App/MenuMateApp.swift`：`@main`，声明两个 Scene：`MenuBarExtra` 和 `Settings`。`MenuBarExtra` 用 `.menuBarExtraStyle(.window)`，label 为 `MenuBarSpeedLabel`，content 为 `MenuBarRootView`。
- `App/AppDelegate.swift`：实现 `NSApplicationDelegate`。
  - `applicationDidFinishLaunching`：初始化 `AppDatabase.shared`、启动 `NetworkMonitorService.shared`、启动 `ClipboardService.shared`、注册全局快捷键、首启检测、30s 后触发 `UpdateChecker.checkInBackground()`。
  - `applicationShouldHandleReopen`：返回 `false` 后调用 `SettingsOpener.open()`（点击 Dock 图标 = 打开设置）。
  - `applicationWillTerminate`：调用各 service 的 `flush()`。

### 3.2 剪贴板模块

**职责**：监听复制 → 过滤 → 去重 → 持久化 → UI 展示 → 写回剪贴板 → 快捷键召唤。

**子模块**：
| 文件 | 职责 |
|---|---|
| `ClipboardService` | actor，持有 `Timer`，每 0.5s 检查 `NSPasteboard.general.changeCount`；变化时构造 `ClipboardItem` 候选，交给 `ClipboardFilter` 决策，决策通过则交给 `ClipboardRepository` |
| `ClipboardFilter` | 纯函数式：判断大小/敏感标记/黑名单/与最近一条是否重复 |
| `ClipboardRepository` | GRDB CRUD：insert、updateLastCopied、togglePin、delete、search、enforceCapacity（500 条上限，收藏豁免）|
| `ImageStore` | 写原图 PNG 到 `images/<uuid>.png`；生成 256px 最长边 JPEG 缩略图 BLOB |
| `ClipboardWriter` | 把 `ClipboardItem` 反向写回 `NSPasteboard.general`（按 type 还原）|
| `ClipboardExporter` | 导出为 JSON 文件 + 图片子目录 |
| Views | SwiftUI 列表、行、预览、独立搜索 `NSPanel` |

### 3.3 网速模块

**职责**：每 1/2/5s 采样接口字节数 → EMA 平滑 → 菜单栏渲染 → 折线图 → 落盘累计 → 聚合查询。

**子模块**：
| 文件 | 职责 |
|---|---|
| `NetworkMonitorService` | actor，持有 `Timer` + `NWPathMonitor`；每个 tick 调 `TrafficCounter` 取目标接口 64-bit 字节数，计算 delta / interval，过 EMA，发布 `NetworkSnapshot` |
| `InterfaceEnumerator` | 列出所有接口；按规则过滤 `lo*` / `bridge*` 等；标识 `utun*` |
| `TrafficCounter` | `sysctl(CTL_NET, AF_LINK, NET_RT_IFLIST2)` → `if_msghdr2` → `if_data64.ifi_ibytes` / `ifi_obytes` |
| `EMASmoother` | `displayed = α * raw + (1-α) * displayed`，α=0.3 |
| `TrafficRepository` | 每分钟边界写一行 `traffic_minutes`；提供 `todayTotals()` / `last30DaysTotals()`；35 天外清理 |
| `PublicIPFetcher` | 顺序请求 ipify → ifconfig.me → ip.sb，5s 总超时 |
| `LocalNetInfo` | `getifaddrs` 拿本地 IPv4；路由表拿网关 |
| `MenuBarSpeedLabel` | 用 `NSAttributedString` 单 string 双行排版；固定宽度 64pt；等宽数字 |

### 3.4 设置 / 偏好模块

**职责**：UI 暴露所有可配项；写入 Defaults / 数据库；变更即时通知各 service。

**机制**：所有偏好项通过 `Defaults` 库（`Defaults.Keys` 集中定义），每个 service 在初始化时订阅相关 key 的变化（`Defaults.publisher(.samplingInterval)`），变更立刻 reconfigure。复杂结构（黑名单列表用 `app_blacklist` 表）走 SQLite。

### 3.5 通用工具

- **日志**：`Logger+App.swift` 定义 `Logger.clipboard`、`Logger.network`、`Logger.db`、`Logger.app` 四个 category；`FileLogSink` 启动时挂钩，把 os_log 同步写到 `~/Library/Logs/MenuMate/menumate.log`，文件 > 5MB 或跨天则轮转。
- **持久化**：`AppDatabase` 单例，`DatabaseQueue` 包装；启动跑 `Migrations.shared.migrate()`。
- **权限**：MVP 无权限申请。预留 `PermissionGate` 协议位置（v1.1 SSID 用）。
- **路径**：`AppPaths.swift` 集中定义所有路径常量（见第 7 章）。

---

## 4. 关键数据模型（Swift 完整源码）

> 全部位于对应 Feature 目录。所有时间字段统一用 `Date`（GRDB 自动转 Unix 秒）。

### 4.1 ClipboardItem

文件：`MenuMate/Features/Clipboard/ClipboardItem.swift`

```swift
import Foundation
import GRDB

/// 剪贴板内容类型。raw value 直接用作 DB 中 `type` 列的字符串。
public enum ClipboardItemType: String, Codable, CaseIterable, DatabaseValueConvertible, Sendable {
    case text       = "text"
    case image      = "image"
    case file       = "file"
    case richText   = "rich_text"
}

/// 一条剪贴板历史记录。与 SQLite 表 `clipboard_items` 一一对应。
public struct ClipboardItem: Codable, Identifiable, Hashable, Sendable, FetchableRecord, PersistableRecord {

    // MARK: GRDB
    public static let databaseTableName = "clipboard_items"

    // MARK: 列
    /// UUID 字符串，主键
    public var id: String
    /// 内容类型
    public var type: ClipboardItemType
    /// 纯文本预览（≤500 字符），UI 列表展示用
    public var previewText: String?
    /// 纯文本全文（仅 text / richText 类型）
    public var fullText: String?
    /// 富文本原始数据相对路径（v1.0 始终为 nil，预留 v1.1）
    public var richDataPath: String?
    /// 原图相对路径，仅 image 类型；相对于 AppPaths.imagesDirectory
    public var imagePath: String?
    /// 缩略图 JPEG 数据，≤200KB；仅 image 类型
    public var thumbnailBlob: Data?
    /// 文件名（含扩展名），仅 file 类型
    public var fileName: String?
    /// 文件完整路径，仅 file 类型
    public var filePath: String?
    /// 来源 App bundle id
    public var sourceBundleId: String?
    /// 来源 App 显示名（本地化后）
    public var sourceAppName: String?
    /// 原始内容字节数
    public var byteSize: Int64
    /// 复制次数（去重时 +1）
    public var copyCount: Int
    /// 是否收藏置顶
    public var isPinned: Bool
    /// 首次记录时间
    public var createdAt: Date
    /// 最后一次复制（含去重更新）时间
    public var lastCopiedAt: Date

    // MARK: GRDB 列名映射
    public enum Columns {
        static let id = Column("id")
        static let type = Column("type")
        static let previewText = Column("preview_text")
        static let fullText = Column("full_text")
        static let richDataPath = Column("rich_data_path")
        static let imagePath = Column("image_path")
        static let thumbnailBlob = Column("thumbnail_blob")
        static let fileName = Column("file_name")
        static let filePath = Column("file_path")
        static let sourceBundleId = Column("source_bundle_id")
        static let sourceAppName = Column("source_app_name")
        static let byteSize = Column("byte_size")
        static let copyCount = Column("copy_count")
        static let isPinned = Column("is_pinned")
        static let createdAt = Column("created_at")
        static let lastCopiedAt = Column("last_copied_at")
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
```

### 4.2 NetworkSnapshot

文件：`MenuMate/Features/Network/NetworkSnapshot.swift`

```swift
import Foundation

/// 单次采样后发布给 UI 的实时快照。不入库。
public struct NetworkSnapshot: Equatable, Sendable {
    /// 上行字节/秒（已 EMA 平滑）
    public var uploadBytesPerSec: Double
    /// 下行字节/秒（已 EMA 平滑）
    public var downloadBytesPerSec: Double
    /// 原始未平滑值，调试用
    public var rawUploadBytesPerSec: Double
    public var rawDownloadBytesPerSec: Double
    /// 当前正在监控的接口名（如 "en0"、"utun4"），多接口求和时为 nil
    public var activeInterface: String?
    /// 采样时刻
    public var timestamp: Date
}

/// 今日 + 本月滚动 30 天累计。
public struct TrafficTotals: Equatable, Sendable {
    public var todayUploadBytes: Int64
    public var todayDownloadBytes: Int64
    public var monthUploadBytes: Int64
    public var monthDownloadBytes: Int64
}

/// 网络静态信息（点开面板时刷新）。
public struct NetworkInfo: Equatable, Sendable {
    public var publicIP: String?       // nil = 获取失败
    public var localIPv4: String?
    public var gatewayIP: String?
}
```

### 4.3 AppSettings & Defaults Keys

文件：`MenuMate/Core/Preferences/Defaults+Keys.swift`

```swift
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

public enum MenuBarMode: String, Codable, Defaults.Serializable, Sendable {
    case combined       // 整合（v1.0 唯一可用）
    // case separated   // v1.1+
}

public enum SamplingInterval: Int, Codable, Defaults.Serializable, CaseIterable, Sendable {
    case one = 1
    case two = 2
    case five = 5
}

extension Defaults.Keys {
    // 通用
    static let launchAtLogin             = Key<Bool>("launchAtLogin", default: false)
    static let menuBarMode               = Key<MenuBarMode>("menuBarMode", default: .combined)

    // 剪贴板
    static let clipboardPersistEnabled   = Key<Bool>("clipboardPersistEnabled", default: true)
    static let clipboardMaxItems         = Key<Int>("clipboardMaxItems", default: 500)
    static let clipboardMaxItemBytes     = Key<Int>("clipboardMaxItemBytes", default: 10 * 1024 * 1024)
    static let ignoreConcealedType       = Key<Bool>("ignoreConcealedType", default: true)

    // 网速
    static let samplingInterval          = Key<SamplingInterval>("samplingInterval", default: .one)
    static let emaEnabled                = Key<Bool>("emaEnabled", default: true)
    static let unitSystem                = Key<UnitSystem>("unitSystem", default: .autoBytes)
    static let interfaceStrategy         = Key<InterfaceStrategy>("interfaceStrategy", default: .defaultRoute)
    static let manualInterfaces          = Key<[String]>("manualInterfaces", default: [])
    static let includeVPNTraffic         = Key<Bool>("includeVPNTraffic", default: true)
    static let lowPowerMode              = Key<Bool>("lowPowerMode", default: false)

    // 首启
    static let didShowWelcome            = Key<Bool>("didShowWelcome", default: false)

    // 更新
    static let lastUpdateCheckAt         = Key<Date?>("lastUpdateCheckAt", default: nil)
    static let dismissedUpdateTag        = Key<String?>("dismissedUpdateTag", default: nil)
}
```

### 4.4 其他模型

文件：`MenuMate/Features/Clipboard/ClipboardFilter.swift` 内：

```swift
public struct ClipboardFilterContext: Sendable {
    public let maxBytes: Int
    public let ignoreConcealed: Bool
    public let blacklistBundleIds: Set<String>
}

public enum ClipboardFilterDecision: Equatable, Sendable {
    case accept                       // 新增一条
    case mergeWithLatest              // 与最新条目内容相同，更新 lastCopiedAt + copyCount
    case rejectTooLarge
    case rejectConcealed
    case rejectBlacklisted
}
```

文件：`MenuMate/Features/Network/InterfaceEnumerator.swift` 内：

```swift
public struct NetworkInterface: Hashable, Sendable {
    public let name: String          // "en0", "utun4"
    public let isPhysical: Bool      // en* / awdl* 排除后
    public let isVPN: Bool           // utun*
    public let isLoopbackOrSystem: Bool  // lo*, bridge*, gif*, stf*, awdl*, llw*, anpi*, ap*
}
```

---

## 5. 关键 API 清单

### 5.1 系统 API（必读必会）

| API | 头文件 / 模块 | 使用位置 |
|---|---|---|
| `NSPasteboard.general` | AppKit | ClipboardService |
| `NSPasteboard.changeCount` | AppKit | 轮询变化点 |
| `pasteboard.canReadObject(forClasses:options:)` | AppKit | 类型探测 |
| `pasteboard.data(forType:)` | AppKit | 取 png/tiff/rtf/html bytes |
| `pasteboard.string(forType: .string)` | AppKit | 纯文本 |
| `pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])` | AppKit | fileURL |
| `NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")` | AppKit | 敏感检测 |
| `NSWorkspace.shared.frontmostApplication` | AppKit | 来源 App |
| `NSRunningApplication.icon` | AppKit | App 图标缓存 |
| `NSStatusItem` / `MenuBarExtra` | AppKit / SwiftUI | 菜单栏 |
| `NSPanel` (子类 `.nonactivatingPanel`, `.hudWindow`) | AppKit | ⌘⌥V 独立面板 |
| `NWPathMonitor` / `NWPath.availableInterfaces` | Network | 默认路由跟随 |
| `getifaddrs` / `freeifaddrs` | Darwin | 接口枚举 + 本地 IPv4 |
| `sysctl(CTL_NET, AF_LINK, NET_RT_IFLIST2, ...)` | Darwin | 64-bit 字节数 (`if_data64`) |
| `Charts.Chart` / `LineMark` | Charts | 折线图 |
| `os.Logger(subsystem:category:)` | os | 日志 |
| `SMAppService.mainApp` | ServiceManagement | 开机自启 |
| `URLSession.shared.data(from:)` | Foundation | 公网 IP + 自更新 |
| `NSPasteboard.clearContents()` + `setData(_:forType:)` | AppKit | 写回 |
| `NSWorkspace.shared.open(_:)` | AppKit | 跳浏览器 |

### 5.2 自定义核心接口签名

> 所有 service 单例都通过 `static let shared` 暴露；构造期不做 IO，初始化在 `start()`。

#### 5.2.1 AppDatabase

文件：`MenuMate/Core/Database/AppDatabase.swift`

```swift
import Foundation
import GRDB

public final class AppDatabase: Sendable {
    public static let shared = try! AppDatabase(path: AppPaths.databaseFile)

    public let writer: any DatabaseWriter   // DatabaseQueue
    public init(path: URL) throws
    public func migrate() throws
}
```

#### 5.2.2 ClipboardService

文件：`MenuMate/Features/Clipboard/ClipboardService.swift`

```swift
import AppKit
import Combine

public actor ClipboardService {
    public static let shared = ClipboardService()

    /// 启动轮询。重复调用幂等。
    public func start() async

    /// 停止轮询并刷新到磁盘。
    public func stop() async

    /// 强制读取当前剪贴板一次（用于调试 / 单测）。
    public func sampleOnce() async

    /// 列表订阅入口。UI 通过此 publisher 实时刷新。
    nonisolated public var itemsPublisher: AnyPublisher<[ClipboardItem], Never> { get }

    /// 收藏 / 取消收藏。
    public func togglePin(itemId: String) async throws

    /// 删除单条（image 类型级联删文件）。
    public func delete(itemId: String) async throws

    /// 清空全部历史。
    public func clearAll() async throws

    /// 把指定条目写回 NSPasteboard.general。
    public func writeBackToPasteboard(itemId: String) async throws
}
```

#### 5.2.3 ClipboardRepository

```swift
public struct ClipboardRepository: Sendable {
    public init(db: any DatabaseWriter)

    public func insert(_ item: ClipboardItem) throws
    public func updateLastCopied(id: String, at: Date) throws
    public func togglePin(id: String) throws
    public func delete(id: String) throws -> ClipboardItem?  // 返回被删项以便清理图片
    public func deleteAll() throws -> [ClipboardItem]
    public func fetchAll(limit: Int? = nil) throws -> [ClipboardItem]
    public func search(query: String, type: ClipboardItemType?) throws -> [ClipboardItem]
    public func latestNonPinned() throws -> ClipboardItem?
    public func enforceCapacity(max: Int) throws -> [ClipboardItem]  // 返回被淘汰的项
}
```

#### 5.2.4 ClipboardFilter

```swift
public enum ClipboardFilter {
    public static func decide(
        candidate: ClipboardItem,
        latest: ClipboardItem?,
        concealedTypes: Set<String>,        // 敏感标记类型
        context: ClipboardFilterContext
    ) -> ClipboardFilterDecision
}
```

#### 5.2.5 ImageStore

```swift
public struct ImageStore: Sendable {
    public init(rootDirectory: URL = AppPaths.imagesDirectory)

    /// 写入原图 PNG；返回相对文件名（如 "A1B2.png"）。
    public func writeOriginal(_ data: Data, id: String) throws -> String
    /// 生成 256px 最长边 JPEG 缩略图（≤200KB），返回 Data。
    public func makeThumbnail(from imageData: Data) throws -> Data
    /// 删除原图文件。
    public func deleteOriginal(relativePath: String) throws
    /// 计算 images 目录总大小（同步，调用方放后台）。
    public func totalBytesOnDisk() throws -> Int64
}
```

#### 5.2.6 ClipboardWriter

```swift
public enum ClipboardWriter {
    /// 把条目按其 type 写回 NSPasteboard.general。
    /// - text / richText: 纯文本（v1.0 不还原 RTF）
    /// - image: png
    /// - file: 单个 fileURL
    @MainActor
    public static func write(_ item: ClipboardItem) throws
}
```

#### 5.2.7 NetworkMonitorService

```swift
public actor NetworkMonitorService {
    public static let shared = NetworkMonitorService()

    public func start() async
    public func stop() async
    public func reconfigure() async   // 设置变更后调用

    nonisolated public var snapshotPublisher: AnyPublisher<NetworkSnapshot, Never> { get }
    nonisolated public var totalsPublisher:   AnyPublisher<TrafficTotals, Never>  { get }

    /// 立即拉取一次网络信息（IP）。由面板 onAppear 触发。
    public func refreshNetworkInfo() async -> NetworkInfo

    /// 最近 60s 的速率历史，供折线图。
    public func recentHistory(seconds: Int) async -> [NetworkSnapshot]
}
```

#### 5.2.8 TrafficCounter

```swift
public enum TrafficCounter {
    public struct InterfaceBytes: Sendable {
        public let name: String
        public let rxBytes: UInt64    // ifi_ibytes (if_data64)
        public let txBytes: UInt64
    }
    /// 一次系统调用读所有接口的 64-bit 字节数。
    public static func readAll() throws -> [InterfaceBytes]
}
```

#### 5.2.9 InterfaceEnumerator

```swift
public enum InterfaceEnumerator {
    public static func all() -> [NetworkInterface]
    public static func defaultRouteInterfaceName(monitor: NWPathMonitor) -> String?
    public static func physicalInterfaceNames() -> [String]
}
```

#### 5.2.10 TrafficRepository

```swift
public struct TrafficRepository: Sendable {
    public init(db: any DatabaseWriter)

    public func appendMinute(tsMinute: Int64, rxDelta: Int64, txDelta: Int64) throws
    public func todayTotals(now: Date = .now, timeZone: TimeZone = .current) throws -> (rx: Int64, tx: Int64)
    public func last30DaysTotals(now: Date = .now) throws -> (rx: Int64, tx: Int64)
    public func purgeOlderThan(days: Int) throws
}
```

#### 5.2.11 EMASmoother

```swift
public struct EMASmoother: Sendable {
    public init(alpha: Double = 0.3, initial: Double = 0)
    public mutating func update(_ raw: Double) -> Double
    public mutating func reset()
}
```

#### 5.2.12 PublicIPFetcher

```swift
public enum PublicIPFetcher {
    /// 顺序请求 api.ipify.org → ifconfig.me → ip.sb，总超时 5s。
    public static func fetch() async -> String?
}
```

#### 5.2.13 LocalNetInfo

```swift
public enum LocalNetInfo {
    public static func localIPv4(interfaceName: String?) -> String?
    public static func defaultGatewayIPv4() -> String?
}
```

#### 5.2.14 HotkeyManager

```swift
import KeyboardShortcuts

public extension KeyboardShortcuts.Name {
    static let toggleClipboardPanel = Self("toggleClipboardPanel",
                                           default: .init(.v, modifiers: [.command, .option]))
}

public enum HotkeyManager {
    @MainActor
    public static func registerAll()
    @MainActor
    public static func showClipboardPanel()
    @MainActor
    public static func hideClipboardPanel()
}
```

#### 5.2.15 UpdateChecker

```swift
public actor UpdateChecker {
    public static let shared = UpdateChecker()

    public struct Result: Sendable, Equatable {
        public let hasUpdate: Bool
        public let latestTag: String        // "v1.0.1"
        public let htmlURL: URL
        public let publishedAt: Date
    }

    public func checkInBackground() async
    public func checkNow() async throws -> Result

    nonisolated public var resultPublisher: AnyPublisher<Result?, Never> { get }
}
```

#### 5.2.16 ByteFormatter

```swift
public enum ByteFormatter {
    /// 速率格式化：自动跳档（1000 进制），保留 1 位小数；< 1 KB/s → "0 KB/s"。
    public static func rate(bytesPerSec: Double, unit: UnitSystem) -> String

    /// 总量格式化：自动跳档，保留 2 位小数。
    public static func total(bytes: Int64, unit: UnitSystem) -> String
}
```

---

## 6. 权限申请清单及触发时机

| 权限 | v1.0 状态 | 触发时机 | 实现 |
|---|---|---|---|
| App Sandbox | **关闭** | — | `MenuMate.entitlements` 不勾选 `com.apple.security.app-sandbox` |
| Hardened Runtime | **关闭** | — | Build Settings: `ENABLE_HARDENED_RUNTIME = NO` |
| 辅助功能（Accessibility） | **不申请** | — | v1.0 不模拟键盘，写回剪贴板即可 |
| 完全磁盘访问 | **不申请** | — | 仅访问用户自己的目录 |
| 位置（Location） | **不申请**（MVP 砍 SSID） | v1.1+ | — |
| 网络访问 | macOS 不需弹窗 | 公网 IP / 自更新 | 直接 URLSession |
| 开机自启 | **用户主动开启** | 设置 → 通用 → 勾选 | `SMAppService.mainApp.register()` |
| 通知 | **不申请** | — | v1.0 无通知 |

> **首启零权限弹窗**是硬需求，违反即视为 P0 缺陷。

---

## 7. 配置文件 / 数据存储路径

> 全部在 `MenuMate/Core/Paths/AppPaths.swift` 集中定义，不允许散落字符串。

```swift
import Foundation

public enum AppPaths {
    /// ~/Library/Application Support/MenuMate
    public static let supportDirectory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("MenuMate", isDirectory: true)
    }()

    /// ~/Library/Application Support/MenuMate/menumate.db
    public static let databaseFile: URL = supportDirectory.appendingPathComponent("menumate.db")

    /// ~/Library/Application Support/MenuMate/images/
    public static let imagesDirectory: URL = supportDirectory.appendingPathComponent("images", isDirectory: true)

    /// ~/Library/Logs/MenuMate/menumate.log
    public static let logFile: URL = {
        let base = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Logs/MenuMate/menumate.log")
    }()

    /// ~/Library/Logs/MenuMate/
    public static let logDirectory: URL = logFile.deletingLastPathComponent()

    /// UserDefaults suite（Defaults 库默认走 standard，不需额外 suite）
    public static let defaultsSuiteName: String? = nil

    /// 启动时确保所有目录存在。
    public static func ensureDirectoriesExist() throws {
        let fm = FileManager.default
        for dir in [supportDirectory, imagesDirectory, logDirectory] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }
}
```

| 路径 | 内容 | 何时写入 |
|---|---|---|
| `~/Library/Application Support/MenuMate/menumate.db` | 主数据库（4 张表） | 启动后持续 |
| `~/Library/Application Support/MenuMate/images/<uuid>.png` | 剪贴板原图 | 每次图片入库 |
| `~/Library/Logs/MenuMate/menumate.log` | 应用日志 | 实时 |
| `~/Library/Logs/MenuMate/menumate.<yyyy-mm-dd>.log` | 轮转后归档 | 每日 / 超 5MB |
| `~/Library/Preferences/io.github.2258093686.MenuMate.plist` | UserDefaults（Defaults 库） | 设置变更 |
| `~/Library/Application Support/MenuMate/exports/` | 用户导出 JSON（用户选目录时可能不在这） | 用户主动导出 |

---

## 8. UI 草图描述

### 8.1 菜单栏（整合模式）

```
状态栏区域 …  [ ↑ 12.3 KB/s ]   <- 第一行
              [ ↓ 1.4 MB/s ]   <- 第二行
                ^^^^^^^^^^^^
                固定宽度 64pt
                等宽数字
                字号 10pt
                颜色 = NSColor.labelColor（暗/亮自适应）
                点击 → 展开下拉面板
```

实现要点：
- 用 `MenuBarExtra` 的 label 参数注入 `MenuBarSpeedLabel`（SwiftUI View）。
- `MenuBarSpeedLabel` 内部用单个 `Text(NSAttributedString)` 包装双行，避免双 `Text` 错位。
- `frame(width: 64, alignment: .trailing)` + `monospacedDigit()`。
- 若实测 SwiftUI label 渲染异常，降级到 `NSStatusItem.button.attributedTitle` + 手动 `NSHostingView`。

### 8.2 下拉面板（点击菜单栏图标，整合模式）

```
┌─────────────────────────────────────────────────┐
│ [横幅：有新版本 v1.0.1 可用 →]   （UpdateBanner）│  仅有新版时显示，可关闭
├─────────────────────────────────────────────────┤
│  ▼ 网速详情                            （可折叠）│
│   ↑ 12.3 KB/s    ↓ 1.4 MB/s     [大字号 22pt] │
│   ┌─────────────────────────────────────────┐  │
│   │ 折线图 240 × 60，蓝=下行、橙=上行      │  │
│   │ X 轴 60s 滚动窗口                     │  │
│   └─────────────────────────────────────────┘  │
│   今日 ↑ 1.2 GB  ↓ 8.3 GB                      │
│   30天 ↑ 25 GB   ↓ 187 GB                       │
│   公网 IP: 1.2.3.4    本地 IP: 192.168.1.10     │
│   网关 IP: 192.168.1.1                          │
│                  （小字）仅统计 App 运行时段      │
├─────────────────────────────────────────────────┤
│  ▼ 剪贴板历史                                    │
│   🔍 [搜索框                              ⌘F]  │
│   [全部] [文本] [图片] [文件] [富文本]         │
│   ──────────────────────────────────────       │
│   ⭐ 📋 [App图标] "示例置顶文本..."    3 分钟前 │
│       预览第二行                                │
│   ──────────────────────────────────────       │
│      🖼️  [App图标] [缩略图 48×48]     1 小时前 │
│   ──────────────────────────────────────       │
│      📄 [App图标] file.pdf            昨天      │
│   ...                                           │
│   ──────────────────────────────────────       │
│   共 132 条  [清空全部]  [导出 JSON]  [⚙ 设置] │
└─────────────────────────────────────────────────┘
```

- 面板宽度：360pt；内容区高度自适应，最高 600pt（超出滚动）。
- 行高：56pt（含两行预览），图片行 56pt（缩略图 48 × 48）。
- 选中行高亮：`Color.accentColor.opacity(0.15)`。
- 键盘交互：↑↓ 选中，Enter 写回剪贴板并关闭面板，⌘1-⌘9 直接粘贴对应序号，Esc 关闭。

### 8.3 独立搜索面板（⌘⌥V）

```
                屏幕中央
┌─────────────────────────────────────────┐
│ 🔍 [自动聚焦的搜索框]                    │
├─────────────────────────────────────────┤
│ 1  "示例文本……"                3 min ago│
│ 2  [图缩略]                     1 h ago │
│ 3  file.pdf                    昨天      │
│ ...                                      │
└─────────────────────────────────────────┘
```

- `NSPanel` 子类：`styleMask = [.titled, .hudWindow, .nonactivatingPanel]`，`isFloatingPanel = true`，`hidesOnDeactivate = true`。
- 宽 520pt × 高 480pt，居中显示。
- Esc / 失焦自动关闭。
- 列表前缀 1-9 数字提示，按 ⌘N 直接选中。

### 8.4 设置窗口

```
┌──────────────────────────────────────────────────┐
│  [通用] [剪贴板] [网速] [关于]                    │
├──────────────────────────────────────────────────┤
│ 通用                                              │
│  ☐ 开机自启                                       │
│  菜单栏模式：[整合 ▼]   （v1.0 仅 1 个选项）      │
│  语言：[简体中文 ▼]                                │
└──────────────────────────────────────────────────┘
```

- 用 SwiftUI `Settings { TabView { ... } }`。
- 窗口尺寸：宽 520pt × 高 380pt。
- 所有控件变更立即生效（Defaults 触发 publisher）。

### 8.5 首启欢迎窗

- 单页：Logo（占位）+ App 名 + 一句话介绍 + GitHub 链接（按钮）+ "开始使用" 按钮。
- 不索取任何权限。
- 关闭后写 `Defaults[.didShowWelcome] = true`。

---

## 9. MVP Checklist（按优先级）

### P0（必须完成才能发 v1.0）

- [ ] P0-01 工程骨架：Xcode 工程 + SPM 三依赖（GRDB / KeyboardShortcuts / Defaults）+ SwiftLint 接入
- [ ] P0-02 `AppDatabase` + 4 张表 migration（clipboard_items / traffic_minutes / app_blacklist / settings）
- [ ] P0-03 `AppPaths.ensureDirectoriesExist()` + `FileLogSink`
- [ ] P0-04 `MenuBarExtra` 显示静态图标（菜单栏出现 = 任务完成）
- [ ] P0-05 `TrafficCounter.readAll()` 通过 `NET_RT_IFLIST2` 拿到所有接口 64-bit 字节数
- [ ] P0-06 `NetworkMonitorService.start()` + EMA + 默认路由跟随 + VPN 开关
- [ ] P0-07 `MenuBarSpeedLabel` 双行渲染 + 固定宽度（5 分钟无抖动）
- [ ] P0-08 `ClipboardService` 0.5s 轮询 + 4 种类型采集 + 来源 App 识别
- [ ] P0-09 `ClipboardFilter`（大小 / 敏感 / 黑名单 / 去重 4 条规则）
- [ ] P0-10 `ClipboardRepository` 增删改查 + `enforceCapacity` 收藏豁免
- [ ] P0-11 `ImageStore` 原图 PNG 落盘 + JPEG 缩略图
- [ ] P0-12 下拉面板 `MenuBarRootView`：网速详情 + 剪贴板列表整合
- [ ] P0-13 `SpeedChart` Swift Charts 60s 滚动折线
- [ ] P0-14 剪贴板列表：搜索 / 类型 Tab / 收藏 / 删除 / 写回 / ⌘1-9 / Esc
- [ ] P0-15 独立搜索面板（⌘⌥V）`NSPanel` + KeyboardShortcuts 注册
- [ ] P0-16 设置窗口 4 个 Tab + Defaults 即时生效
- [ ] P0-17 `TrafficRepository` 每分钟落盘 + 今日 + 滚动 30 天聚合
- [ ] P0-18 `PublicIPFetcher` 三源回退 + 5s 超时
- [ ] P0-19 `LocalNetInfo` 本地 IPv4 + 网关
- [ ] P0-20 `UpdateChecker` GitHub Releases API + 横幅
- [ ] P0-21 `SMAppService` 开机自启注册 / 注销
- [ ] P0-22 首启欢迎窗（零权限弹窗）
- [ ] P0-23 单元测试覆盖：ClipboardFilter / EMASmoother / ByteFormatter / Migration
- [ ] P0-24 GitHub Actions release.yml：tag → archive → DMG → gh release
- [ ] P0-25 README：安装 + Gatekeeper 绕过教程（`xattr -dr com.apple.quarantine /Applications/MenuMate.app`）+ 截图
- [ ] P0-26 zh-Hans `Localizable.strings` 覆盖所有可见文案
- [ ] P0-27 性能：闲置 CPU < 1%、内存 < 80MB（无图片）/ < 250MB（500 条 100 图）

### P1（应当完成；缺少不阻塞发版但视为遗憾）

- [ ] P1-01 JSON 导出（含图片子目录）
- [ ] P1-02 黑名单编辑器 UI
- [ ] P1-03 全局快捷键改键 UI（KeyboardShortcuts 提供）
- [ ] P1-04 失效文件条目灰显
- [ ] P1-05 图片体积告警横幅（> 2GB 提示）
- [ ] P1-06 低电量模式自动降采样
- [ ] P1-07 日志轮转每日 + 超 5MB
- [ ] P1-08 `MenuBarSpeedLabel` 若 SwiftUI 渲染异常，降级到 `NSStatusItem` + `NSHostingView`
- [ ] P1-09 GRDB schema 自动备份（升级前 copy db）

### P2（可选 / v1.1 候选）

- [ ] P2-01 富文本 RTF/HTML 完整保真
- [ ] P2-02 Wi-Fi SSID + dBm（可选位置权限开关）
- [ ] P2-03 菜单栏分离模式
- [ ] P2-04 Sparkle 自动安装
- [ ] P2-05 英文本地化
- [ ] P2-06 自动模拟 ⌘V 粘贴

---

## 10. 构建与运行步骤

### 10.1 一次性环境准备

```bash
# 1. Xcode 16+（含 macOS 26 SDK）
xcode-select -p

# 2. 工具链
brew install create-dmg swiftlint swiftformat gh

# 3. 克隆
git clone https://github.com/2258093686/AI-vibe-coding.git
cd AI-vibe-coding
```

### 10.2 日常开发

```bash
# 打开工程
open MenuMate.xcodeproj

# Xcode 内：Product → Run (⌘R)
# 或命令行：
xcodebuild -project MenuMate.xcodeproj \
           -scheme MenuMate \
           -configuration Debug \
           -destination 'platform=macOS,arch=arm64' \
           build
```

首次 build 时 Xcode 会自动解析 SPM 依赖（GRDB / KeyboardShortcuts / Defaults），等待完成。

### 10.3 运行测试

```bash
xcodebuild test \
  -project MenuMate.xcodeproj \
  -scheme MenuMate \
  -destination 'platform=macOS,arch=arm64'
```

### 10.4 Lint

```bash
swiftlint --strict
swiftformat --lint MenuMate MenuMateTests
```

### 10.5 本地打 DMG

```bash
# 1. Release Archive
xcodebuild archive \
  -project MenuMate.xcodeproj \
  -scheme MenuMate \
  -configuration Release \
  -archivePath build/MenuMate.xcarchive \
  -destination 'generic/platform=macOS'

# 2. 导出 .app
xcodebuild -exportArchive \
  -archivePath build/MenuMate.xcarchive \
  -exportOptionsPlist scripts/ExportOptions.plist \
  -exportPath build/export

# 3. 打 DMG
bash scripts/create-dmg.sh build/export/MenuMate.app build/MenuMate-1.0.0-arm64.dmg
```

`scripts/create-dmg.sh` 内核：

```bash
#!/usr/bin/env bash
set -euo pipefail
APP="$1"; OUT="$2"
create-dmg \
  --volname "MenuMate" \
  --window-size 540 380 \
  --icon-size 96 \
  --icon "MenuMate.app" 140 190 \
  --app-drop-link 400 190 \
  "$OUT" "$APP"
```

### 10.6 发布流程

```bash
# 1. 改版本号
bash scripts/bump-version.sh 1.0.0

# 2. 提交 + 打 tag
git add -A && git commit -m "release: v1.0.0"
git tag v1.0.0
git push origin main --tags

# 3. CI（.github/workflows/release.yml）自动：
#    - archive
#    - create-dmg
#    - gh release create v1.0.0 build/*.dmg --notes-file CHANGELOG.md
```

### 10.7 安装后用户操作（README 必须写）

```bash
# 装上后首次打开提示"已损坏"或"无法验证开发者"：
xattr -dr com.apple.quarantine /Applications/MenuMate.app

# 或：右键 → 打开 → 仍要打开
# 或：系统设置 → 隐私与安全性 → "仍要打开"
```

---

## 11. 自测用例清单（可勾选）

> 测试在干净的 macOS 26 用户账户下进行。每次发版前完整跑一遍。

### 11.1 安装与首启

- [ ] T-01 双击 DMG → 拖到 Applications → 首次打开走 Gatekeeper 绕过教程后能启动
- [ ] T-02 启动后菜单栏出现图标，**未弹任何权限对话框**
- [ ] T-03 首启欢迎窗出现一次，关闭后再次启动不再出现
- [ ] T-04 Dock 出现图标，点击 Dock 图标打开设置窗口

### 11.2 剪贴板

- [ ] T-10 在 Finder 复制一个文件 → 历史出现 file 类型条目，文件名 + 路径正确
- [ ] T-11 在 Safari 选中网页文字复制 → 历史出现 text 或 rich_text 类型，纯文本预览正确
- [ ] T-12 在预览复制一张图 → 历史出现 image 类型，缩略图显示，原图存在于 `~/Library/Application Support/MenuMate/images/`
- [ ] T-13 在 1Password 复制密码 → 历史**不出现**该条目
- [ ] T-14 在 Terminal 复制 → 历史**不出现**（默认黑名单）
- [ ] T-15 连续复制同一段文字 5 次 → 历史只有一条，`copy_count = 5`，置顶
- [ ] T-16 复制 > 10MB 的内容 → 历史**不出现**
- [ ] T-17 收藏一条 → 列表置顶；超过 500 条后该收藏条目**未被淘汰**
- [ ] T-18 历史超过 500 条时，最旧非收藏条目被淘汰，对应图片文件被删除
- [ ] T-19 选中条目按 Enter → 系统剪贴板内容更新；手动 ⌘V 粘贴正确
- [ ] T-20 按 ⌘⌥V → 独立面板出现在屏幕中央，搜索框自动聚焦
- [ ] T-21 在独立面板按 ⌘3 → 粘贴第 3 条
- [ ] T-22 按 Esc → 面板关闭
- [ ] T-23 搜索框输入关键字 → 列表即时过滤
- [ ] T-24 类型 Tab 切到 "图片" → 仅显示 image 类型条目
- [ ] T-25 关闭 App 重新启动 → 历史完整保留（落盘开关开）
- [ ] T-26 设置 → 关闭落盘 → 重启 App → 历史清空
- [ ] T-27 "导出 JSON" → 生成 JSON 文件 + images 子目录

### 11.3 网速

- [ ] T-30 菜单栏持续显示两行速率 5 分钟，目测无明显抖动
- [ ] T-31 触发大流量下载（如 `curl -o /dev/null http://speedtest.tele2.net/100MB.zip`）→ 下行速率快速上升
- [ ] T-32 切换 Wi-Fi 网络 → 速率短暂归零后跟随新接口，**不出现负数**
- [ ] T-33 启动 VPN 后默认路由切到 utun → 速率正常显示
- [ ] T-34 设置 → "VPN 流量计入" 关闭 + VPN 开启 → 速率回退到物理接口
- [ ] T-35 设置 → 监控接口 "所有物理接口求和" → 速率 = 多接口之和
- [ ] T-36 单位制切到 Mbps → 数值按 ×8/1e6 显示
- [ ] T-37 采样间隔切到 5s → 数值更新频率明显放慢
- [ ] T-38 打开下拉面板：实时大字、折线图、累计数字、IP 三项全显示
- [ ] T-39 公网 IP 在面板打开时刷新一次；断网时显示 "获取失败"
- [ ] T-40 累计流量：当日跨 00:00 后自动归零；本月滚动 30 天连续
- [ ] T-41 关闭 App 1 小时后重启 → 累计流量数值保留（不含关闭期间）

### 11.4 设置与开机自启

- [ ] T-50 设置 → 通用 → 开机自启勾选 → 重启 Mac → MenuMate 自动启动
- [ ] T-51 取消开机自启 → 重启 Mac → 不自动启动
- [ ] T-52 全局快捷键改成 ⌘⌥C → 旧 ⌘⌥V 失效，新组合生效
- [ ] T-53 添加 `com.apple.Safari` 到黑名单 → 在 Safari 复制不再入库
- [ ] T-54 EMA 平滑关闭 → 速率数字跳动更剧烈（肉眼可见）
- [ ] T-55 低电量模式开启 + 电池 ≤20% 不接电源 → 采样间隔自动变 5s

### 11.5 自更新

- [ ] T-60 启动 30s 后自动检查；GitHub 上有新 tag 时面板顶部出现横幅
- [ ] T-61 点击横幅 → 浏览器打开 Releases 页
- [ ] T-62 关闭横幅 → 当前版本不再提示该 tag
- [ ] T-63 设置 → 关于 → "检查更新" → 手动触发检查

### 11.6 性能

- [ ] T-70 Activity Monitor：MenuMate 闲置 CPU 占用 < 1%
- [ ] T-71 Activity Monitor：内存 < 80MB（无图片历史）
- [ ] T-72 500 条历史 + 100 张图：内存 < 250MB
- [ ] T-73 菜单栏下拉打开延迟 < 100ms（肉眼即时）
- [ ] T-74 ⌘⌥V 召唤独立面板延迟 < 100ms

### 11.7 容错

- [ ] T-80 拔网线 → 速率显示 0；接回 → 自动恢复
- [ ] T-81 把数据库文件删除后启动 → 自动重建空数据库，App 不崩溃
- [ ] T-82 把 images 目录手动删除 → 缩略图仍能展示（来自 BLOB），原图条目点击预览显示"原图丢失"
- [ ] T-83 日志文件 > 5MB → 启动时自动轮转，旧文件命名 `menumate.<日期>.log`
- [ ] T-84 GitHub API 限流（返回 403）→ 自更新静默失败，不打扰用户

---

文档完。工程师拿到本文档即可开工。如需新增 / 调整字段，先改本文档再改代码，禁止口头约定。
