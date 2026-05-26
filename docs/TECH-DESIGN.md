# MenuMate · 技术评估与设计文档（TECH-DESIGN v1.0）

| 字段 | 值 |
|---|---|
| 对应 PRD | docs/PRD.md v1.0 |
| 评估日期 | 2026-05-23 |
| 目标平台 | macOS 26 Tahoe + Apple Silicon (arm64) |
| 评估结论 | **整体可行**，按本文档调整 MVP 范围后建议直接开工 |

---

## 1. 总体结论

PRD 设计成熟、模块边界清晰，技术风险点都已在 R1-R6 标注。核心结论：

1. **技术栈方向正确**：SwiftUI `MenuBarExtra` + SQLite + Network.framework 是 macOS 26 的当家组合，没有更优解。
2. **MVP 范围偏大**，按 PRD 全做预计 8 周；建议砍 3 个高风险/低 ROI 功能，缩到 **5-6 周**，详见第 5 章。
3. **依赖策略**：能用现成的就用现成的（用户已确认），引入 4 个明星开源库（GRDB / KeyboardShortcuts / Defaults / Sparkle 候选），全部 MIT 许可、Swift Package Manager 集成，无传染性。
4. **没有需要私有 API 的功能**；所有功能在公开 API 范围内可实现。
5. **唯一需位置权限的 SSID/dBm 已砍**，MVP 启动后**零权限弹窗**，用户首启体验干净。

---

## 2. 子需求可行性评估表

| PRD 节 | 功能 | 可行性 | 风险等级 | MVP 决策 | 备注 |
|---|---|---|---|---|---|
| 4.1.1 | 剪贴板轮询采集（4 种类型） | ✅ 标准方案 | 低 | **保留** | `NSPasteboard.changeCount` 轮询 0.5s |
| 4.1.2 | 过滤规则（大小/敏感标记/黑名单/去重） | ✅ | 低 | **保留** | `ConcealedType` 业界共识 |
| 4.1.3 | 容量与淘汰（500 条 + 收藏豁免） | ✅ | 低 | **保留** | SQL `ORDER BY last_copied_at LIMIT` |
| 4.1.4 | 明文 SQLite 持久化 + 图片落盘 | ✅ | 低 | **保留** | 文件系统级隔离足够 |
| 4.1.5 | 菜单栏点击 + 全局快捷键 ⌘⌥V | ✅ | 中 | **保留** | 用 KeyboardShortcuts 库 |
| 4.1.6 | 面板 UI（搜索/Tab/⌘1-9/Esc） | ✅ | 中 | **保留** | SwiftUI 原生可做 |
| 4.1.6 | **富文本（RTF/HTML）完整保真还原** | ⚠️ 跨 App 不可控 | 高 (R2) | **砍** | MVP 仅存纯文本预览；类型标记保留为 `rich_text`，写回时回退纯文本 |
| 4.1.7 | 收藏 / 导出 JSON | ✅ | 低 | **保留** | 图片单独导出到子目录 |
| 4.2.1 | sysctl / getifaddrs 读字节数 | ✅ | 低 | **保留** | 用 `getifaddrs` + `if_data64` |
| 4.2.1 | EMA 平滑 / 低电量模式 | ✅ | 低 | **保留** | 纯算法 |
| 4.2.2 | 默认路由跟随 / 求和 / 手动 | ✅ | 低 | **保留** | `NWPathMonitor` 替代 `SCNetworkReachability` |
| 4.2.3 | 菜单栏两行文字渲染 | ✅ | 中 (R3) | **保留** | `NSStatusItem.button.attributedTitle` + 固定宽度容器 |
| 4.2.4 | 每分钟流量落盘 + 当日累计 | ✅ | 低 | **保留** | `traffic_minutes` 表 |
| 4.2.4 | **本月滚动 30 天统计** | ✅ | 低 | **保留** | 简单聚合查询，工时小 |
| 4.2.5 | 折线图（最近 60s） | ✅ | 低 | **保留** | Swift Charts |
| 4.2.5 | 公网 IP 三源回退 | ✅ | 低 | **保留** | URLSession + 5s 超时 |
| 4.2.5 | **本地 IP / 网关 IP** | ✅ | 低 | **保留** | `getifaddrs` + `sysctl` 路由表 |
| 4.2.5 | **Wi-Fi SSID + 信号强度 (dBm)** | ⚠️ 需位置权限 | 高 | **砍** | macOS 14+ Apple 限制；保留"网络信息"区只显示 IP |
| 4.3 | **菜单栏"分离"模式** | ⚠️ 动态重建 MenuBarExtra | 高 (R5) | **砍** | MVP 仅整合模式；设置项隐藏 |
| 4.4 | 设置窗口（Settings 场景） | ✅ | 低 | **保留** | SwiftUI `Settings` 原生 |
| 4.5 | 自更新检查（GitHub Releases API） | ✅ | 低 | **保留** | 横幅提示 + 跳转浏览器 |
| 6 | SMAppService 开机自启 | ✅ | 低 | **保留** | macOS 13+ 官方推荐 |
| 9 | DMG 不签名分发 + GitHub Actions CI | ✅ | 中 (R1) | **保留** | README 提供 `xattr -dr com.apple.quarantine` 教程 |

---

## 3. 高风险需求说明

### R1 · 未签名分发的用户上手成本（保留）
- **应对**：README 提供清晰的图文步骤（终端命令 / 右键打开 / 系统设置 → 安全性"仍要打开"）；DMG 内附简短 README.txt；首次启动若识别到从 Quarantine 路径运行可弹引导。
- **不做**：花 $99 + 公证流程，与"开源免费"定位不符。

### R3 · 菜单栏文字宽度抖动（保留）
- **应对**：用 `NSStatusItem.button` + 自定义 `NSView`，固定宽度 ~64pt（容纳 "999.9 MB/s"）；数字部分用等宽数字（`monospacedDigit()` modifier 或 SF Mono 字体特性 `tnum`）。两行文字用 `NSAttributedString` 单 string 多行排版，避免双 label 错位。
- **验证**：手动构造极端值（0.1 KB/s ↔ 999.9 MB/s）30 秒来回切换，目测无跳动即通过。

### R4 · SCNetworkReachability 在 macOS 26 是否 deprecated（已规避）
- **决策**：**完全不用** `SCNetworkReachability`，改用 `NWPathMonitor`（`Network.framework`，macOS 10.14+ 推荐 API）。`NWPath.availableInterfaces` 第一个就是默认路由接口，能直接拿到 `NWInterface.Name`。

### R6 · 图片体积控制（保留 + 增强）
- **应对**：每次写入图片后异步算总目录大小（`du`-like），若超过 2 GB 在面板顶部显示黄色横幅 "剪贴板图片占用 X GB，建议清理"；用户在设置里可看到"图片存储占用"并一键清理图片类历史。
- **MVP 简化**：仅在打开面板时检查一次，不做实时监听。

---

## 4. 各模块推荐技术选型

### 4.1 项目工程
| 项 | 选型 | 理由 |
|---|---|---|
| 工程类型 | 单 target Xcode 工程（不分模块包） | MVP 体量小，Swift Package 拆分增加心智负担 |
| 最低部署 | macOS 26.0 | PRD 锁定，可直接用最新 API |
| 架构 | Swift 6 + 严格并发 | macOS 26 默认 Swift 6；用 `@MainActor` / `actor` 管理 ClipboardService、NetworkMonitorService |
| Swift Package Manager | 用于所有第三方依赖 | Xcode 原生支持，无需 CocoaPods/Carthage |
| 代码风格 | SwiftLint + .swiftformat | 仓库内 pre-commit hook |

### 4.2 第三方依赖（4 个，全部 MIT）
| 库 | 用途 | 仓库 | 必要性 |
|---|---|---|---|
| **GRDB.swift** | SQLite ORM | `groue/GRDB.swift` | ★★★ 比手写 sqlite3 安全很多；支持 Codable、迁移、连接池 |
| **KeyboardShortcuts** | 全局快捷键 + 改键 UI | `sindresorhus/KeyboardShortcuts` | ★★★ Carbon API 自己封装至少 2 天 |
| **Defaults** | 类型安全的 UserDefaults 包装 | `sindresorhus/Defaults` | ★★ 大幅减少 settings 模板代码（KV 表只存复杂结构如黑名单） |
| **Sparkle** | 自更新（可选） | `sparkle-project/Sparkle` | ★ MVP 可不引入，自己写 GitHub API 调用 + 横幅；若要"有新版本"提示更稳健可加。**默认不加**，保持轻量 |

**Sparkle 决策**：MVP 用自己写的 ~50 行 URLSession 调用（PRD 4.5 已描述）。Sparkle 适合"自动下载+安装"场景，与 PRD"不自动下载"冲突，反而是过度依赖。

### 4.3 核心模块技术选型

#### ClipboardService
- **轮询**：`Timer.publish(every: 0.5)` + `@MainActor` 检查 `NSPasteboard.general.changeCount`
- **类型识别**：按 PRD 优先级，用 `pasteboard.canReadObject(forClasses:)` 探测
- **来源 App**：`NSWorkspace.shared.frontmostApplication` 在 changeCount 跳变瞬间立刻读取（毫秒级时间差可接受）
- **App 图标**：`NSRunningApplication.icon` → 缓存到内存（key = bundleId），UI 渲染时不重复加载
- **写回剪贴板**：`NSPasteboard.general.clearContents()` + `setData(_, forType:)`，按原始类型还原（图片用 png、文件用 fileURL）

#### NetworkMonitorService
- **接口枚举 + 字节数读取**：`getifaddrs` + `ifa_data` cast 为 `if_data` 结构体（注意 macOS 上字段名 `ifi_ibytes`/`ifi_obytes`，类型 `UInt32` 会回绕 → 用 `if_data64` 通过 `sysctl(CTL_NET, AF_LINK, NET_RT_IFLIST2, ...)` 拿 64-bit 计数器避免回绕）
- **默认路由跟随**：`NWPathMonitor` 全局单例，监听 `path.availableInterfaces.first?.name`
- **过滤规则**：`lo*` / `bridge*` / `gif*` / `stf*` / `awdl*` / `llw*` / `anpi*` / `ap*` 永远不计入；`utun*` 受 VPN 开关控制
- **速率计算**：`(now_bytes - last_bytes) / interval`；接口切换时丢弃当前 sample 避免负数
- **EMA**：`displayed = α * raw + (1-α) * displayed`，α=0.3
- **持久化**：每分钟边界（`Date().timeIntervalSince1970 / 60` 跳变）写一行 `traffic_minutes`

#### 菜单栏渲染（R3 关键）
- **不**用 `MenuBarExtra(_, systemImage:)`，用 `MenuBarExtra` + 自定义 label 视图
- macOS 14+ 的 `MenuBarExtra` label 接受任意 SwiftUI View；用 `Text` + `.monospacedDigit()` + 固定 `.frame(width: 64)` 双行排版
- 若 MenuBarExtra 的 label 实测有边距问题（已知 SwiftUI 在 macOS 13/14 上 label 渲染有限制），降级方案：手动 `NSStatusItem` + SwiftUI 包装（用 `NSHostingView` 注入 button.view）

#### 下拉面板
- `MenuBarExtra` 用 `.menuBarExtraStyle(.window)` 模式（macOS 13+），可渲染任意 SwiftUI
- 网速详情区 + 剪贴板列表区竖排（用户已确认整合模式）；可折叠用 `DisclosureGroup`
- **折线图**：Swift Charts `Chart { LineMark(...) }`，60 个采样点滚动窗口，性能没问题

#### 独立搜索面板（⌘⌥V）
- `NSPanel` 子类（`.nonactivatingPanel` + `.hudWindow` style）+ `NSHostingController` 注入 SwiftUI
- 屏幕中央显示；`Esc` / 失焦关闭
- `⌘1-⌘9`：用 SwiftUI `.keyboardShortcut("1", modifiers: .command)` 绑定到列表第 N 项

#### 持久化
- GRDB `DatabaseQueue` 单例；schema migration v1 创建 PRD 第 5 章全部表
- `traffic_minutes` 每天后台清理 35 天外旧数据（启动时跑一次 + 每 24h 跑一次）
- 图片：原图 `~/Library/Application Support/MenuMate/images/<uuid>.png`；缩略图（256px 最长边、JPEG ≤200KB）作为 BLOB 入 SQLite，避免读列表时大量 IO

#### 自更新
- `URLSession` GET `https://api.github.com/repos/2258093686/AI-vibe-coding/releases/latest`
- 解析 `tag_name`（去 `v` 前缀）vs `Bundle.main.infoDictionary["CFBundleShortVersionString"]`
- 语义版本比较：自己写 ~10 行（拆点号比较），不引依赖
- 横幅 UI：`@State` 控制；点击 → `NSWorkspace.shared.open(URL(string: html_url))`

#### 日志
- 用 Apple 官方 `os.Logger`（统一接口）+ 自定义 FileLogHandler 写 `~/Library/Logs/MenuMate/menumate.log`
- 日志轮转：启动时检查文件 > 5MB 或日期 != 今天则 rotate

#### CI/CD
- `.github/workflows/release.yml`：tag 触发 → `xcodebuild archive` → `create-dmg` (Homebrew) 打包 → `gh release create` 上传
- 用 macOS-14 runner（macOS-26 runner 上线时切换）

### 4.4 文件目录结构

```
/MenuMate.xcodeproj
/MenuMate/
  App/
    MenuMateApp.swift              # @main, MenuBarExtra + Settings scene
    AppDelegate.swift              # 生命周期、SMAppService
  Features/
    Clipboard/
      ClipboardService.swift       # 轮询 + 过滤 + 去重
      ClipboardRepository.swift    # GRDB CRUD
      ClipboardItem.swift          # 数据模型
      Views/
        ClipboardListView.swift
        ClipboardSearchPanel.swift # ⌘⌥V 独立面板
        ClipboardItemRow.swift
    Network/
      NetworkMonitorService.swift  # NWPathMonitor + getifaddrs 采样
      InterfaceEnumerator.swift    # 接口列表、过滤规则
      TrafficRepository.swift      # traffic_minutes 持久化
      PublicIPFetcher.swift        # 三源回退
      Views/
        NetworkDetailView.swift
        SpeedChart.swift           # Swift Charts
        MenuBarSpeedLabel.swift
    Settings/
      SettingsView.swift           # Tab 切换
      GeneralTab.swift
      ClipboardTab.swift
      NetworkTab.swift
      AboutTab.swift
    Updater/
      UpdateChecker.swift
  Core/
    Database/
      AppDatabase.swift            # GRDB DatabaseQueue + migrations
      Migrations.swift
    Hotkey/
      HotkeyManager.swift          # KeyboardShortcuts wrapper
    Logging/
      Logger.swift                 # os.Logger + FileLogHandler
    Preferences/
      Defaults+Keys.swift          # Defaults 库的 key 定义
  Resources/
    Assets.xcassets
    zh-Hans.lproj/Localizable.strings
/MenuMateTests/
  ClipboardServiceTests.swift
  NetworkMonitorTests.swift
  DatabaseMigrationTests.swift
/docs/
/.github/workflows/release.yml
```

---

## 5. 推荐 MVP 范围（v1.0）

### ✅ 包含
- 剪贴板：4 种类型采集（含富文本但仅纯文本预览/写回）、过滤、去重、500 条上限、收藏、搜索、Tab、⌘1-9、⌘⌥V、JSON 导出、写回剪贴板
- 网速：菜单栏两行实时显示、自动跳档/Mbps、3 种接口策略、VPN 开关、EMA、低电量、采样间隔
- 下拉面板：实时速率大字、60s 折线图、今日 + 本月滚动 30 天累计、公网/本地/网关 IP
- 设置：通用/剪贴板/网速/关于 4 个 Tab（按 PRD 4.4，去掉"菜单栏模式"项）
- 开机自启（SMAppService）、自更新检查、日志、首启引导（无权限弹窗）
- DMG 分发 + GitHub Actions CI

### ❌ 砍出 v1.0（移到 v1.1+）
| 砍项 | 理由 | 降级方案 |
|---|---|---|
| Wi-Fi SSID + 信号强度 | macOS 14+ 需位置权限，首启权限弹窗破坏体验 | 网络信息区不显示该字段；v1.1 加"可选开启"开关 |
| 富文本完整保真（RTF/HTML 数据落盘 + 还原） | R2 风险高，跨 App 还原效果不可控 | type=`rich_text` 标记保留，仅存纯文本预览，写回时回退纯文本 |
| 菜单栏"分离"模式 | R5 动态重建 MenuBarExtra 复杂，受益小 | 仅支持"整合"模式；设置项隐藏 |

### 🚫 PRD 已明确不在 v1.0（不变）
- 自动模拟 ⌘V、按 App 分流量、Sparkle 自动安装、iCloud 同步、英文、遥测、加密、签名公证

---

## 6. 按周拆分开发里程碑（共 6 周）

| 周 | 主题 | 关键交付 | 验证标准 |
|---|---|---|---|
| **W1** | 工程骨架 + 数据层 | Xcode 工程、SPM 依赖接入、GRDB schema 迁移、Defaults keys、日志系统、`MenuBarExtra` 显示静态图标 | 启动后菜单栏出现图标；db 文件创建；日志能写入 |
| **W2** | 网速核心 | NetworkMonitorService（NWPathMonitor + getifaddrs 64bit）、3 种接口策略、EMA、菜单栏两行文字渲染（含宽度容器） | 菜单栏实时显示速率 5 分钟无抖动；切 Wi-Fi 自动跟随；VPN 开关生效 |
| **W3** | 剪贴板核心 | ClipboardService 轮询、4 类型采集、过滤规则、去重、容量淘汰、GRDB 持久化、图片落盘 + 缩略图 | 复制各类型能入库；1Password 复制不入库；超 500 条淘汰收藏豁免 |
| **W4** | 面板 UI | 下拉面板（网速详情 + 剪贴板列表整合）、Swift Charts 折线图、搜索 + Tab、独立搜索面板（⌘⌥V）、⌘1-9 粘贴 | 所有交互可用；面板打开 <100ms |
| **W5** | 设置 + 流量统计 + 自更新 | 4 个设置 Tab、KeyboardShortcuts 改键、流量分钟级落盘 + 今日/本月聚合、公网 IP 三源回退、自更新横幅、SMAppService | 设置项即时生效；自更新检测能识别新 tag |
| **W6** | 打磨 + 发布 | 性能 profiling（CPU/内存达标）、首启引导、README + Gatekeeper 教程、GitHub Actions CI、DMG 打包、内测修 bug | 全部验收标准通过；CI 产出 DMG；占位图标准备就绪 |

**缓冲**：每周预留 0.5 天处理意外（macOS 26 API 行为变化、SwiftUI MenuBarExtra 坑等）。如顺利，W6 末可直接发 v1.0。

---

## 7. 已确认的关键技术决策清单

| # | 决策点 | 结论 |
|---|---|---|
| D1 | 第三方依赖策略 | **轻依赖白名单**：GRDB.swift + KeyboardShortcuts + Defaults 三个常驻；Sparkle 不引入（自写 ~50 行 URLSession 检查） |
| D2 | SQLite 访问层 | GRDB.swift，不用 SwiftData/Core Data |
| D3 | 全局快捷键 | KeyboardShortcuts 库，含改键 UI |
| D4 | 网速底层 API | `NWPathMonitor`（默认路由跟随）+ `sysctl NET_RT_IFLIST2` 拿 `if_data64`（64-bit 字节数，避免回绕）；不用 `SCNetworkReachability` |
| D5 | 菜单栏渲染 | `MenuBarExtra` + 自定义 label View，固定宽度容器 ~64pt，`monospacedDigit()` 等宽数字；若 SwiftUI label 有边距问题降级到手写 `NSStatusItem` |
| D6 | 富文本（RTF/HTML） | **MVP 砍保真**，仅记类型 + 纯文本预览，写回纯文本 |
| D7 | Wi-Fi SSID/dBm | **MVP 砍**，避免位置权限；v1.1 作为可选项 |
| D8 | 菜单栏分离模式 | **MVP 砍**，仅整合模式 |
| D9 | 折线图 | Swift Charts（macOS 13+ 原生），60s 滚动窗口 |
| D10 | 图片存储 | 原图文件系统 PNG，缩略图 BLOB 入 SQLite |
| D11 | 自更新 | 自写 GitHub Releases API 调用 + 横幅，不引 Sparkle |
| D12 | 流量统计窗口 | 当日 (自然日 00:00 重置) + 本月滚动 30 天，traffic_minutes 表保留 35 天 |
| D13 | 设置存储 | Defaults 库（UserDefaults 包装）管简单项；SQLite settings 表仅存复杂结构（黑名单列表用单独表已有） |
| D14 | 并发模型 | Swift 6 严格并发；Service 用 `actor`，UI/Service 边界用 `@MainActor` |
| D15 | 日志 | `os.Logger` + 自写 FileLogHandler，每日轮转保留 7 天 |
| D16 | 工程结构 | 单 target，按 Feature 分目录；不拆 SPM 子包 |
| D17 | CI | GitHub Actions：tag 触发 `xcodebuild archive` → `create-dmg` → `gh release create` |
| D18 | 沙盒 | **关闭**（DMG 分发），Hardened Runtime 也不开（不公证） |
| D19 | 部署目标 | macOS 26.0，arm64 only |
| D20 | 首启 | 单步欢迎页 + GitHub 链接 + 开始按钮；**零权限弹窗** |

---

## 8. 待补与后续追踪

| 项 | 说明 |
|---|---|
| App 主图标 | PRD TBD1，占位图先用 SF Symbol `network` 衍生；不阻塞开发 |
| macOS 26 SwiftUI MenuBarExtra label 行为 | W1 第一个 spike：用真机验证两行文字渲染，不行就走 NSStatusItem 降级（计入 W2 工时） |
| `if_data64` via sysctl 在 macOS 26 的实测 | W2 第一天 spike：验证字段对齐和字节数稳定性 |
| GitHub Actions macOS-26 runner 可用性 | W6 切换；如未到位继续用 macOS-14 runner，Xcode SDK 通过 `XCODE_VERSION` 控制 |
| Localizable.strings 国际化骨架 | v1.0 仅 zh-Hans，但所有用户可见文案必须走 `String(localized:)`，为 v1.1 加英文留口 |

---

文档完。架构师确认 → 进入 W1 工程初始化。
